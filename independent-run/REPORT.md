# Independent reproduction of the Gemara Windows line-ending experiment (#721)

Date: 16 December 2026. Folder: `C:\Users\ipsit\gemara-independent-test`.

## 1. Question

Do the documented checks (`make test`, `make tidycheck`, `make cuefmtcheck`) behave differently on a fresh Windows checkout of `gemaraproj/gemara` depending on `core.autocrlf`, and does PR #751 (`.gitattributes` pinning LF) change the outcome?

## 2. Who did what

- **Ipsita typed and ran every command in her own Windows PowerShell 5.1 window** and took every screenshot. This covers the version checks, the private CUE installs, the three clones and inspections, and the three `Run-Scenario` runs.
- **An AI coding assistant** did the read-only inspection in stage 1 (repository files, Makefile, CI configuration and PR #751 read through `gh`), wrote the PowerShell helper `metadata\run-checks.ps1` and the command blocks, and read the saved logs to check that the summaries matched them. the AI assistant did not run any of the clone or check commands in this folder.
- An earlier reproduction (in a different folder, `C:\Users\ipsit\gemara-721-*`) was run by the AI assistant. This report compares against it in section 7.

## 3. Environment (recorded, with screenshots 01 and 02)

| Item | Value | Source |
|---|---|---|
| OS | Windows, build 26300 (the registry product name reads "Windows 10 Home Single Language") | `logs\windows-version.txt` |
| Shell | Windows PowerShell 5.1 | screenshot 01 |
| Git | 2.51.1.windows.1 | `logs\environment.txt` |
| Go | go1.26.2 windows/amd64 | `logs\go-version.txt` |
| GNU Make | 4.4.1 | screenshot 01 |
| System Git config | `core.autocrlf=true` in `C:/Program Files/Git/etc/gitconfig` | logs 05 to 07 |
| CUE on PATH ("global") | **v0.15.1** at the time of the runs (see 3.1) | log 04 |
| CUE v0.18.0 | private copy: `cue-bin-0.18\cue.exe` | log 04 |
| CUE v0.15.1 | private copy: `cue-bin\cue.exe` | log 03 |

### 3.1 Deviation: the global CUE changed

At the start the global `cue` was v0.18.0 (screenshot 02, 17:26). By the time of the private installs, `C:\Users\ipsit\go\bin\cue.exe` reported v0.15.1 and its modified time was **17:31:43**, before the private install at 17:35:01 and not caused by it (log 04 shows the timestamp). I do not know what replaced it. Because of this, both versions were run by full path from the private copies, and the global one was used only for `make test`. Screenshots 03 and 04 show this as it happened.

### 3.2 CUE version used by CI (checked, not assumed)

`.github/workflows/ci.yml` calls the composite action `./.github/actions/validate-cue` with no override. The action's `cue-version` input defaults to **`v0.15.1`**. `release.yml` also pins `v0.15.1`, and `cue.mod/module.cue` has `language version v0.15.1`. CI runs on `ubuntu-latest`, and its Go version comes from `cmd/go.mod` (`go 1.26`). The user's installed v0.18.0 is therefore not CI's version.

## 4. Method

1. Three isolated fresh clones of `https://github.com/gemaraproj/gemara.git`, with `core.autocrlf` set per clone **before** any files were written, using `git clone -c core.autocrlf=<value>`. For PR #751: `git clone --no-checkout -c core.autocrlf=true`, then `git fetch origin pull/751/head:pr-751`, then `git checkout pr-751`.
2. Recorded for each clone: branch, HEAD SHA, `core.autocrlf` with its source, `git ls-files --eol`, the count of tracked files with `w/crlf`, and `git status`.
3. `metadata\run-checks.ps1` (sha256 `35ee8c15…2e4c`) ran, in each clone: `make test` (once), then `make tidycheck` and `make cuefmtcheck` with CUE v0.18.0 and with CUE v0.15.1. Complete stdout and stderr went to one log per check, and `git status` was recorded after each. The clone was reset (`git checkout -- .`, `git clean -fd`) between checks, with Ipsita's approval for those disposable clones only.
4. The original `gemara_clone` and PR #751 were not touched.

## 5. Clones

| Scenario | Directory | Branch / HEAD | `core.autocrlf` (effective) | CRLF files on disk | The 3 key files |
|---|---|---|---|---|---|
| 1 | `s1-main-crlf-true` | `main` / `879a71c11046acd87db13dc9e98db5a1d29d06fd` | true | 252 | `i/lf w/crlf` |
| 2 | `s2-main-crlf-false` | `main` / `879a71c11046acd87db13dc9e98db5a1d29d06fd` | false (local overrides system `true`) | 0 | `i/lf w/lf` |
| 3 | `s3-pr751-crlf-true` | `pr-751` / `5d075b6062d7d7bd3df99e9e0fd67f9d4e326f51` (merge-base = `main` `879a71c…`) | true | 233 | `i/lf w/lf attr/text eol=lf` |

The three key files are `controlcatalog.cue`, `cue.mod/module.cue` and `cmd/internal/cmd/testdata/openapi.golden.yaml`. PR #751 adds one file, `.gitattributes`, with two lines: `*.cue text eol=lf` and `cmd/internal/cmd/testdata/*.yaml text eol=lf`.

## 6. Results (actual outcomes, taken from the logs)

| Check | Scenario 1: `main`, autocrlf=true | Scenario 2: `main`, autocrlf=false | Scenario 3: PR #751, autocrlf=true |
|---|---|---|---|
| `make test` (global cue v0.15.1) | **FAIL** (exit 2): only `TestGoldenDocument` in `internal/cmd/projection` | PASS | PASS |
| `make tidycheck`, CUE v0.18.0 | FAIL (exit 2) | FAIL (exit 2) | FAIL (exit 2) |
| `make cuefmtcheck`, CUE v0.18.0 | FAIL (exit 2); 12 files listed, then a syntax error | FAIL (exit 2); 7 files listed, then a syntax error | FAIL (exit 2); 7 files listed, then a syntax error |
| `make tidycheck`, CUE v0.15.1 | **FAIL** (exit 2); `M cue.mod/module.cue` | PASS (exit 0) | PASS (exit 0) |
| `make cuefmtcheck`, CUE v0.15.1 | **FAIL** (exit 2); 18 `.cue` files listed | PASS (exit 0) | PASS (exit 0) |

Logs: `logs\08-s<N>-<check>-<cue>.txt`, and the on-screen summaries in `logs\08-s<N>-summary.txt`.

## 7. Observations

1. **With CI's CUE version (v0.15.1), the three scenarios separate cleanly.** Scenario 1 fails all three checks. Scenarios 2 and 3 pass all three. Scenarios 1 and 2 are the same commit and differ only in `core.autocrlf`, so with these tools CRLF on disk is what makes `main` fail on this machine. Scenario 3 has `autocrlf=true` like Scenario 1 and passes, so PR #751's `.gitattributes` removed the failure here.
2. **With v0.18.0, `tidycheck` and `cuefmtcheck` fail in all three scenarios, including the control and the PR.** The log shows why, and it is not line endings: `cuefmtcheck` stops with "old-style alias syntax (=) is not allowed as of language version v0.18.0" at `metadata.cue:51` and `:54`, and `tidycheck` rewrites `cue.mod/module.cue` into a new format (`language: version: "v0.15.1"`). This matches the open issue gemara#666. A user on v0.18.0 cannot tell the line-ending effect from this failure. The file counts listed by v0.18.0 `cuefmtcheck` (12 in Scenario 1, 7 in the other two) are consistent with CRLF adding failures, but the output stops at the syntax error, so I do not treat that as conclusive.
3. **`make test` is affected too.** In Scenario 1 exactly one test failed, `TestGoldenDocument`; every other package passed. The most likely cause is the golden file `openapi.golden.yaml` being CRLF on disk, but I did not verify the cause beyond the fact that the failure disappears in Scenarios 2 and 3.
4. **PR #751 does not make the whole tree LF.** 233 tracked files are still CRLF on disk in Scenario 3, against 252 in Scenario 1. The PR's two rules cover only `*.cue` and the testdata YAML files (about 19 files). The other files are still CRLF, but none of the checks I ran failed because of them.
5. The checks produce a misleading message in Scenario 1: `Error: cue.mod is not tidy. Please run 'make tidy' and commit the changes`, although the contributor changed nothing.

## 8. Agreement with the earlier run (done by the AI assistant)

| Earlier finding | This run |
|---|---|
| `make test` fails on `main` + CRLF only on `TestGoldenDocument`; passes in the other two | Same |
| With v0.18.0, `tidycheck` and `cuefmtcheck` fail in all three | Same |
| With v0.15.1: `main` + CRLF fails both; PR #751 + CRLF passes both; `main` + LF passes both | Same |
| `cuefmtcheck` v0.15.1 lists 18 files in Scenario 1 | Same (18) |
| v0.18.0 `cuefmtcheck` lists 12 / 7 / 7 files | Same (12 / 7 / 7) |

Every result was the same. This is a repeat on the same machine by a different operator following a different script, not an independent machine.

## 9. Limitations

- One machine (Windows, build 26300), one run per check. I did not repeat each run.
- `make test` ran only with the global CUE (v0.15.1) on PATH. I did not test whether the tests use the `cue` binary.
- Fresh clones only. I did not test an existing checkout that already has CRLF files.
- No Windows CI job, no other Git versions, no other `core.autocrlf` values (`input`).
- PR #751 is open and not reviewed. The results are for its head `5d075b6`.
- The global CUE changed unexpectedly during the session (3.1).
- Screenshots show the commands and summaries. Full output is in the logs (the `go test` output is about 139 KB).
- The logs and screenshots contain the Windows user name and paths. Check them before publishing.

## 10. Operator errors during the session (no effect on the results)

- Stage 3a: the first inspection block used a relative log path and then changed directory, so it failed before producing output. The clone was fine. It was re-run with an absolute path (log 05 records the re-run).
- Stage 4a: the same mistake with `Tee-Object logs\08-s1-summary.txt`. No check log was created, all clones were clean, and the run was repeated with an absolute path.
- Both mistakes were in the command blocks written by the AI assistant, not in Ipsita's typing.

## 11. How to reproduce

1. Install Git for Windows, Go, GNU Make, and CUE v0.15.1 and v0.18.0 into private folders:
   `$env:GOBIN="$PWD\cue-bin"; go install cuelang.org/go/cmd/cue@v0.15.1` and the same with `cue-bin-0.18` and `@v0.18.0`.
2. Clone three times, setting the config before checkout:
   `git clone -c core.autocrlf=true <repo> s1-main-crlf-true`
   `git clone -c core.autocrlf=false <repo> s2-main-crlf-false`
   `git clone --no-checkout -c core.autocrlf=true <repo> s3-pr751-crlf-true`, then `git fetch origin pull/751/head:pr-751` and `git checkout pr-751` inside it.
3. Dot-source `metadata\run-checks.ps1` and run `Run-Scenario -Id s1 -Dir s1-main-crlf-true` (and `s2`, `s3`), using **absolute** paths for any `Tee-Object` log.
4. Compare the `08-s*-summary.txt` files with this report.

See `EVIDENCE-INDEX.md` for every screenshot, its log, command and result.
