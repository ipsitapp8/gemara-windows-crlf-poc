#!/usr/bin/env python3
"""Re-check each repository finding listed in the proposal.

Clones the public repositories into a temporary folder and prints one line per
finding: CONFIRMED, CHANGED (the repository has moved on, so update the
proposal) or SKIPPED (a tool or the network was missing).

Needs git. Findings about example files also need cue v0.15.x on PATH.
Uses only the Python standard library.
"""

import os
import re
import shutil
import stat
import subprocess
import tempfile
import urllib.error
import urllib.request

ORG = "https://github.com/gemaraproj/"
REPOS = ["gemara", "go-gemara", "gemara-mcp", "website", ".github"]
ACTION = "https://github.com/revanite-io/osps-baseline-action"
RELEASE = "v1.6.0"
EXAMPLES = {
    "how-to/threat-assessment/capabilities.yaml": "CapabilityCatalog",
    "how-to/threat-assessment/threat-catalog.yaml": "ThreatCatalog",
    "how-to/control-catalog/control-catalog.yaml": "ControlCatalog",
    "how-to/guidance-catalog/guidance-example.yaml": "GuidanceCatalog",
    "how-to/mapping-document/mapping-document.yaml": "MappingDocument",
    "how-to/risk-catalog/risk-catalog-example.yaml": "RiskCatalog",
    "how-to/policy/policy-example.yaml": "Policy",
}


def run(args, cwd=None):
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True, errors="replace")


def status(url):
    try:
        with urllib.request.urlopen(url, timeout=20) as response:
            return response.status
    except urllib.error.HTTPError as error:
        return error.code
    except (urllib.error.URLError, OSError):
        return None


def report(number, title, ok, detail):
    label = "SKIPPED" if ok is None else "CONFIRMED" if ok else "CHANGED"
    print(f"{number:>2}. {label:<9} {title}\n      {detail}")


def force_remove(func, path, _):
    os.chmod(path, stat.S_IWRITE)
    func(path)


def main():
    work = tempfile.mkdtemp(prefix="gemara-findings-")

    def path(*parts):
        return os.path.join(work, *parts)

    def read(*parts):
        try:
            with open(path(*parts), encoding="utf-8") as handle:
                return handle.read()
        except FileNotFoundError:
            return ""

    try:
        for repo in REPOS:
            run(["git", "clone", "-q", ORG + repo + ".git", path(repo)])
        run(["git", "clone", "-q", ACTION + ".git", path("action")])
        for repo in REPOS:
            head = run(["git", "-C", path(repo), "rev-parse", "--short", "HEAD"]).stdout.strip()
            print(f"{repo} at {head}")
        print()

        # 1. Baseline scans keep SARIF only.
        scanners = ["gemara", "go-gemara", "gemara-mcp", "website"]
        files = {r: read(r, ".github", "workflows", "baseline-scanner.yml") for r in scanners}
        sarif = [r for r, text in files.items() if re.search(r'upload-sarif:\s*"true"', text)]
        days = {m for text in files.values() for m in re.findall(r"retention-days:\s*(\d+)", text)}
        pin = re.search(r"osps-baseline-action@([0-9a-f]{40})", files["gemara"])
        action = run(["git", "-C", path("action"), "show", f"{pin.group(1)}:action.yml"]).stdout if pin else ""
        forced = 'FINAL_OUTPUT_FORMAT="sarif"' in action
        report(1, "Weekly baseline scans save SARIF, not Gemara evaluation logs",
               len(sarif) == 4 and forced, f"upload-sarif is true in {sarif}, kept for {sorted(days)} days")

        # 2. Go SDK lags the specification.
        sdk = re.search(r'SchemaVersion = "([^"]+)"', read("go-gemara", "version.go"))
        tags = run(["git", "-C", path("gemara"), "tag", "--list", "v*.*.*", "--sort=-v:refname"]).stdout.split()
        latest = next((t for t in tags if "-" not in t), "unknown")
        sdk = sdk.group(1) if sdk else "unknown"
        report(2, "go-gemara types are generated from an older specification", sdk != latest,
               f"go-gemara {sdk}, latest specification {latest}")

        # 3. Website examples: released schema against main.
        if shutil.which("cue"):
            run(["git", "-C", path("gemara"), "worktree", "add", "-q", path("release"), RELEASE])
            failed = {"release": [], "gemara": []}
            for tree in failed:
                for example, kind in EXAMPLES.items():
                    result = run(["cue", "vet", "-c", "-d", "#" + kind, ".", path("website", *example.split("/"))], cwd=path(tree))
                    if result.returncode != 0:
                        failed[tree].append(os.path.basename(example))
            report(3, f"Website examples pass on {RELEASE} and some fail on main",
                   not failed["release"] and bool(failed["gemara"]),
                   f"fail on {RELEASE}: {failed['release']}, fail on main: {failed['gemara']}")
        else:
            report(3, "Website examples against main", None, "cue is not on PATH")

        # 4. MCP lexicon path.
        raw = "https://raw.githubusercontent.com/gemaraproj/gemara/{}/docs/lexicon.yaml"
        old, new = status(raw.format("v1.4.1")), status(raw.format(RELEASE))
        embedded = re.search(r'gemara-version:\s*"([^"]+)"', read("gemara-mcp", "internal", "server", "lexicon.yaml"))
        wanted = "/docs/lexicon.yaml" in read("gemara-mcp", "internal", "server", "mode.go")
        report(4, "gemara-mcp asks for a lexicon path that no longer exists",
               None if new is None else wanted and new == 404,
               f"v1.4.1 gives {old}, {RELEASE} gives {new}, built-in copy says {embedded.group(1) if embedded else '?'}")

        # 5. Shared catalog ids in gemara-mcp.
        catalogs = {n: read("gemara-mcp", ".github", n + ".yaml") for n in ("capabilities", "threats", "controls")}
        ids = {n: (re.search(r"^  id:\s*(\S+)", text, re.M) or [None, None])[1] for n, text in catalogs.items()}
        report(5, "The three gemara-mcp catalogs share one metadata.id", len(set(ids.values())) == 1, str(ids))

        # 6. gemara-mcp catalogs miss newer features.
        text = catalogs["capabilities"].lower()
        report(6, "gemara-mcp's capability catalog leaves out the migrate tool and the about resource",
               "migrat" not in text and "gemara://about" not in text,
               "neither 'migrat' nor 'gemara://about' appears in capabilities.yaml")

        # 7. CUE versions differ.
        versions = {
            "gemara CI": re.search(r"default:\s*'(v[^']+)'", read("gemara", ".github", "actions", "validate-cue", "action.yml")),
            "website CI": re.search(r"cmd/cue@(\S+)", read("website", ".github", "workflows", "deploy.yml")),
            "tutorial": re.search(r"cmd/cue@(\S+)", read("website", "tutorials", "first-control-catalog", "index.md")),
            "go-gemara CI": re.search(r"cmd/cue@(\S+)", read("go-gemara", ".github", "workflows", "ci.yml")),
        }
        found = {k: v.group(1) if v else None for k, v in versions.items()}
        report(7, "CI and the tutorial use different CUE versions", len(set(found.values())) > 1, str(found))

        # 8. Quickstart link.
        link = re.search(r"quickstart-guide:\s*(\S+)", read(".github", ".github", "security-insights.yml"))
        code = status(link.group(1)) if link else None
        report(8, "The quickstart link in the organisation's security-insights.yml is broken",
               None if code is None or code == 403 else code == 404, f"{link.group(1) if link else 'no link'} gives {code}")

        # 9. Self assessments.
        pending = [r for r in scanners if "Self assessment has not yet been completed" in read(r, "security-insights.yml")]
        report(9, "No repository has completed its security self assessment", len(pending) == 4, str(pending))

        # 10. Size limit named in the gemara-mcp controls.
        handler = read("gemara-mcp", "internal", "server", "validate.go")
        limited = re.search(r"max\w*(size|bytes|len)|len\(input\.ArtifactContent\)\s*>", handler, re.I)
        report(10, "gemara-mcp's validate tool has no input size check, although control C01 asks for one",
               "C01.TR01" in catalogs["controls"] and not limited,
               "read internal/server/validate.go yourself to be sure")
    finally:
        shutil.rmtree(work, onerror=force_remove)


if __name__ == "__main__":
    main()
