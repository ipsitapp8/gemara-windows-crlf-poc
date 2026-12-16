# Gemara onboarding chain

A small example that follows one problem, gemaraproj/gemara#721, through the Gemara model:
objective, capability, failure mode, control, policy, evaluation, audit.

| File | Artifact |
| --- | --- |
| `artifacts/01-guidance-catalog.yaml` | One objective |
| `artifacts/02-capability-catalog.yaml` | One capability |
| `artifacts/03-mapping-document.yaml` | Link from the objective to the capability |
| `artifacts/04-threat-catalog.yaml` | One failure mode |
| `artifacts/05-control-catalog.yaml` | One control with three requirements |
| `artifacts/06-policy.yaml` | A draft policy that adopts the control and the OSPS Baseline |
| `artifacts/07-evaluation-log.yaml` | Written by `scripts/run_checks.py` |
| `artifacts/08-audit-log.yaml` | A sample finding based on the evaluation log |

## Run it

Needs Python 3.9+, git, make and CUE v0.15.x. `make test` also needs Go.

```bash
# Run the documented checks on two fresh clones and write the evaluation log
python scripts/run_checks.py --ref main --out artifacts/07-evaluation-log.yaml

# The same checks against the proposed fix
python scripts/run_checks.py --ref refs/pull/751/head --out pr751-log.yaml

# Recheck the findings listed in the proposal
python scripts/verify_findings.py

# Validate a file against the released schema
cue vet -c -d '#ControlCatalog' github.com/gemaraproj/gemara@v1.6.0 artifacts/05-control-catalog.yaml
```

Add `--skip-go` if Go is not installed. `make test` is then recorded as "Not Run".

After rerunning `run_checks.py`, update `collected-at` and `target.id` in `08-audit-log.yaml`
so that they match the new log.

## Status

- The files target Gemara v1.6.0. `06-policy.yaml` does not validate on `main`, where the shape of
  `contacts` has changed.
- The evaluation log in this folder is from my own Windows run on 16 December 2026 (Windows 11, cue v0.15.1,
  `main` at `dfa12cb965b7`). Log: `independent-run/logs/10-run-checks.txt`. It was made with
  `run_checks.py`, an AI-written script.
- The files and scripts were drafted with AI assistance and need a human review. The
  artifacts are marked `Software Assisted` for that reason.
