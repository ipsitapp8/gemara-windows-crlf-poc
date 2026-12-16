# Gemara on Windows: a line-ending reproduction (PoC)

A small, reproducible experiment behind [gemaraproj/gemara#721](https://github.com/gemaraproj/gemara/issues/721) (documented checks fail on a fresh Windows checkout) and my proposed fix, [PR #751](https://github.com/gemaraproj/gemara/pull/751).

It is evidence for my OpenSSF/LFX mentorship application, "Dogfooding Gemara's Onboarding". Nothing here changes the Gemara repository.

## The question

With Git for Windows and `core.autocrlf=true`, do `make test`, `make tidycheck` and `make cuefmtcheck` fail on an untouched clone of `main`, and does the `.gitattributes` in PR #751 fix it?

## Setup

Three fresh clones of `gemaraproj/gemara`, with `core.autocrlf` set **before** checkout:

| Scenario | Ref | `core.autocrlf` | CRLF files on disk |
|---|---|---|---|
| S1 | `main` (`879a71c`) | `true` | 252 |
| S2 (control) | `main` (`879a71c`) | `false` | 0 |
| S3 | PR #751 (`5d075b6`) | `true` | 233 (the PR only pins `*.cue` and CLI test data) |

CI uses CUE v0.15.1 (the default in `.github/actions/validate-cue/action.yml`), so that is the version that matters. I also ran CUE v0.18.0.

## Results (CUE v0.15.1, the version CI uses)

| Check | S1 `main`, true | S2 `main`, false | S3 PR #751, true |
|---|---|---|---|
| `make test` | Fail (`TestGoldenDocument`) | Pass | Pass |
| `make tidycheck` | Fail | Pass | Pass |
| `make cuefmtcheck` | Fail | Pass | Pass |

With CUE v0.18.0, `tidycheck` and `cuefmtcheck` fail in all three clones for an unrelated reason ([gemara#666](https://github.com/gemaraproj/gemara/issues/666)), so v0.18.0 cannot show this effect.

## Layout

- `independent-run/`: my own run, typed in my PowerShell window. `REPORT.md` (full write-up), `EVIDENCE-INDEX.md` (screenshot to command to log, with SHA-256 hashes), `logs/`, `screenshots/`, `metadata/run-checks.ps1`.
- `go-gemara-chain/`: draft capability, threat, candidate control and evaluation log for one go-gemara feature (`bundle.Assemble`). Drafted with AI assistance, passes `cue vet` on v1.6.0.
- `onboarding-chain/`: one problem (#721) followed through the Gemara model: objective, capability, failure mode, control, policy, evaluation, audit. Eight artifacts, plus `run_checks.py` (runs the documented checks on fresh clones and writes the evaluation log) and `verify_findings.py` (re-checks repository findings). Its evaluation log is from my own Windows run on 16 December 2026 (`independent-run/logs/10-run-checks.txt`). See its README for status.
- `first-run/`: the earlier run, with the evidence report, the Gemara artifacts I drafted for #721 (capabilities, threats, control catalog, two evaluation logs), a friction log, `sdk-test/` and the reproduction scripts.

## Who did what

The first run (`first-run/`) was scripted and executed by an AI coding assistant. I then repeated the experiment myself in `independent-run/`: I typed the commands and took the screenshots, and the assistant only wrote the helper script and read the logs. `independent-run/REPORT.md` section 2 gives the details. All results agreed.

## Limits

- One Windows machine, one run per scenario. The "independent" run is a second operator on the same machine, not a second machine.
- `make test` used the `cue` on my PATH.
- Fresh clones only. I did not test an existing CRLF checkout or Windows CI.
- PR #751 is open and not yet reviewed by a maintainer.
- Logs and screenshots show my Windows username and folder paths.
- I did not modify or push to the Gemara repository.

## Reproduce

Read `independent-run/REPORT.md` (last section) for the exact commands. In short: clone with `git clone -c core.autocrlf=<value> ...`, then `git ls-files --eol`, `make test`, `make tidycheck`, `make cuefmtcheck`.
