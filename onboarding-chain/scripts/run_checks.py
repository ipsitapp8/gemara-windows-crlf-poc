#!/usr/bin/env python3
"""Run Gemara's documented checks on fresh clones and write a Gemara EvaluationLog.

Clones the repository twice, once with core.autocrlf=true and once with false,
runs each documented make target in both clones, and writes one assessment log
per (requirement, setting) pair.

Needs git, make and cue on PATH. `make test` also needs Go.
Uses only the Python standard library. The log is written as JSON-compatible
YAML, so `cue vet` reads it directly.

Example:
    python run_checks.py --ref main --out ../artifacts/07-evaluation-log.yaml
"""

import argparse
import json
import os
import platform
import shutil
import stat
import subprocess
import tempfile
from datetime import datetime, timezone

CATALOG = "GEMARA.SPEC.CTL"
POLICY = "GEMARA.SPEC.POL"
CONTROL = "GEMARA.SPEC.CTL01"
CHECKS = [
    ("cuefmtcheck", "AR01", "PLAN01"),
    ("tidycheck", "AR02", "PLAN02"),
    ("test", "AR03", "PLAN03"),
]
SETTINGS = [("true", "autocrlf-on"), ("false", "autocrlf-off")]


def now():
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def run(args, cwd=None):
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True, errors="replace")


def first_line(args):
    result = run(args)
    return result.stdout.splitlines()[0].strip() if result.stdout else "not found"


def clone(repo, ref, autocrlf, dest):
    for args in (
        ["git", "clone", "-q", "-c", f"core.autocrlf={autocrlf}", "--no-checkout", repo, dest],
        ["git", "-C", dest, "fetch", "-q", "origin", ref],
        ["git", "-C", dest, "checkout", "-q", "--detach", "FETCH_HEAD"],
    ):
        result = run(args)
        if result.returncode != 0:
            raise SystemExit(f"{' '.join(args)} failed:\n{result.stderr}")
    return run(["git", "-C", dest, "rev-parse", "HEAD"]).stdout.strip()


def assess(target, requirement, plan, setting, group, cwd, skip):
    log = {
        "requirement": {"reference-id": CATALOG, "entry-id": f"{CONTROL}.{requirement}"},
        "plan": {"reference-id": POLICY, "entry-id": plan},
        "description": f"Run make {target} on an unchanged clone made with core.autocrlf={setting}",
        "applicability": [group],
        "steps": [f"git clone -c core.autocrlf={setting}", f"make {target}"],
    }
    if skip:
        log.update({"result": "Not Run", "message": f"make {target} was skipped on this machine"})
        return log
    log["start"] = now()
    result = run(["make", target], cwd=cwd)
    log["end"] = now()
    log["steps-executed"] = 2
    log["result"] = "Passed" if result.returncode == 0 else "Failed"
    log["message"] = f"make {target} exited with code {result.returncode}"
    return log


def overall(results):
    for value in ("Failed", "Unknown", "Needs Review", "Not Run"):
        if value in results:
            return value
    return "Passed"


def force_remove(func, path, _):
    # Git marks objects read-only, which stops rmtree on Windows.
    os.chmod(path, stat.S_IWRITE)
    func(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--repo", default="https://github.com/gemaraproj/gemara.git")
    parser.add_argument("--ref", default="main", help="branch, tag or refs/pull/N/head")
    parser.add_argument("--out", default="evaluation-log.yaml")
    parser.add_argument("--skip-go", action="store_true", help="record `make test` as Not Run")
    args = parser.parse_args()

    work = tempfile.mkdtemp(prefix="gemara-checks-")
    logs = []
    commit = ""
    try:
        for setting, group in SETTINGS:
            dest = os.path.join(work, group)
            commit = clone(args.repo, args.ref, setting, dest)
            for target, requirement, plan in CHECKS:
                skip = args.skip_go and target == "test"
                log = assess(target, requirement, plan, setting, group, dest, skip)
                print(f"autocrlf={setting:<5} make {target:<12} {log['result']}")
                logs.append(log)
    finally:
        shutil.rmtree(work, onerror=force_remove)

    result = overall([log["result"] for log in logs])
    environment = f"{platform.system()} {platform.release()}, {first_line(['git', '--version'])}, {first_line(['cue', 'version'])}"
    document = {
        "metadata": {
            "id": "GEMARA.SPEC.EVAL",
            "type": "EvaluationLog",
            "gemara-version": "1.6.0",
            "version": "0.1.0",
            "description": f"Documented checks on fresh clones of {args.ref} at {commit[:12]}",
            "date": now(),
            "author": {"id": "run-checks", "name": "run_checks.py", "type": "Software"},
            "mapping-references": [
                {"id": CATALOG, "title": "Gemara Specification Controls", "version": "0.1.0"},
                {"id": POLICY, "title": "Gemara Specification Contribution Policy", "version": "0.1.0"},
            ],
        },
        "target": {
            "id": f"gemaraproj/gemara@{commit[:12]}",
            "name": "Gemara specification repository",
            "type": "Software",
            "environment": environment,
        },
        "result": result,
        "evaluations": [
            {
                "name": "Documented checks pass on a fresh clone",
                "result": result,
                "message": f"{sum(l['result'] == 'Passed' for l in logs)} of {len(logs)} assessments passed",
                "control": {"reference-id": CATALOG, "entry-id": CONTROL},
                "assessment-logs": logs,
            }
        ],
    }
    with open(args.out, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(document, handle, indent=2)
        handle.write("\n")
    print(f"overall: {result}. Wrote {args.out}")


if __name__ == "__main__":
    main()
