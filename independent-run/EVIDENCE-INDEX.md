# Evidence index

Every screenshot below was captured by Ipsita from her own Windows terminal. No screenshot was generated, edited or recreated. Files named "Screenshot 2026-12-16 HHMMSS.png" are Windows' default names; the "Intended name" column is what they should be renamed to. The mapping was made by looking at each image and matching its capture time to the log's modified time.

## Screenshots

| # | Current file name | Intended name | Command(s) shown | Raw log(s) | What it shows | Captured | SHA-256 (first 16) |
|---|---|---|---|---|---|---|---|
| 1 | 01-environment.png | 01-environment.png | Versions typed by hand: git --version, go version, cue version, make --version (PS 5.1) | —  (typed directly, no log; values repeated in logs/environment.txt, go-version.txt, cue-version.txt via shot 02) | All tools present: Git 2.51.1.windows.1, Go 1.26.2, CUE v0.18.0 (global at the time), GNU Make 4.4.1 | 17:25:17 | 4e11789fef965011 |
| 2 | 02-tool-version.png | 02-tool-version.png | git --version, go version and cue version, each piped through Tee-Object into logs\environment.txt, go-version.txt, cue-version.txt | logs/environment.txt, go-version.txt, cue-version.txt (windows-version.txt has no screenshot) | Same versions saved to logs | 17:26:40 | 347d986705cbb856 |
| 3 | Screenshot 2026-12-16 173533.png | 03-cue-0.15.1-install.png | Private install: $env:GOBIN=cue-bin; go install cuelang.org/go/cmd/cue@v0.15.1; private cue version; global cue version | logs/03-install-cue-0.15.1.txt | Private cue = v0.15.1. Global cue ALSO v0.15.1 (unexpected, see REPORT 3.1) | 17:35:33 | 9a2c847361afa12b |
| 4 | Screenshot 2026-12-16 173733.png | 04-cue-0.18.0-private-and-global.png | Private install of v0.18.0 (cue-bin-0.18); versions of both private copies; Get-Command cue and its LastWriteTime | logs/04-install-cue-0.18.0.txt | v0.18.0 and v0.15.1 private copies present; global = C:\Users\ipsit\go\bin\cue.exe, modified 17:31:43, v0.15.1 | 17:37:33 | 5204c4d287f6bb06 |
| 5 | Screenshot 2026-12-16 174053.png | 05-scenario1-main-autocrlf-true.png | Scenario 1: inspection of s1-main-crlf-true (branch, HEAD, core.autocrlf with source, git ls-files --eol, CRLF count, git status) | logs/05-scenario1-main-autocrlf-true.txt | main, HEAD 879a71c…, autocrlf true (system + local), 3 key files w/crlf, 252 CRLF files, clean status | 17:40:53 | 942c56405ecdfe50 |
| 6 | Screenshot 2026-12-16 174207.png | 06-scenario2-main-autocrlf-false.png | Scenario 2: clone with -c core.autocrlf=false, then the same inspection | logs/06-scenario2-main-autocrlf-false.txt | main, HEAD 879a71c…, local false overrides system true, 3 key files w/lf, 0 CRLF files | 17:42:08 | d6d1316e948b3e52 |
| 7 | Screenshot 2026-12-16 174349.png | 07-scenario3-pr751-autocrlf-true.png | Scenario 3: clone --no-checkout, fetch pull/751/head, checkout pr-751, inspection incl. .gitattributes and merge-base | logs/07-scenario3-pr751-autocrlf-true.txt | HEAD 5d075b6…, merge-base = origin/main 879a71c…, .gitattributes 2 lines, 3 key files w/lf attr/text eol=lf, 233 CRLF files | 17:43:49 | af642a486dd25576 |
| 8 | Screenshot 2026-12-16 175056.png | 08-scenario1-checks-summary.png | Run-Scenario -Id s1 -Dir s1-main-crlf-true | logs/08-s1-summary.txt + logs/08-s1-<check>-<cue>.txt (5 files) | test FAIL; tidycheck FAIL (v0.18.0, v0.15.1); cuefmtcheck FAIL (v0.18.0, v0.15.1) | 17:50:56 | 39e999307a34ef42 |
| 9 | Screenshot 2026-12-16 175527.png | 08-scenario2-checks-summary.png | Run-Scenario -Id s2 -Dir s2-main-crlf-false | logs/08-s2-summary.txt + logs/08-s2-<check>-<cue>.txt (5 files) | test PASS; v0.18.0 tidycheck/cuefmtcheck FAIL; v0.15.1 tidycheck/cuefmtcheck PASS | 17:55:27 | d64acf93743e2635 |
| 10 | Screenshot 2026-12-16 180133.png | 08-scenario3-checks-summary.png | Run-Scenario -Id s3 -Dir s3-pr751-crlf-true | logs/08-s3-summary.txt + logs/08-s3-<check>-<cue>.txt (5 files) | test PASS; v0.18.0 tidycheck/cuefmtcheck FAIL; v0.15.1 tidycheck/cuefmtcheck PASS | 18:01:34 | 595dc39da09e3217 |

## Scenarios, commands and results

| Scenario | Clone | Setup command | Check command | Result (CUE v0.15.1 = CI) |
|---|---|---|---|---|
| 1: main, autocrlf=true | s1-main-crlf-true | git clone -c core.autocrlf=true <repo> | Run-Scenario -Id s1 | FAIL test; FAIL tidycheck; FAIL cuefmtcheck (18 files) |
| 2: main, autocrlf=false | s2-main-crlf-false | git clone -c core.autocrlf=false <repo> | Run-Scenario -Id s2 | PASS, PASS, PASS |
| 3: PR #751, autocrlf=true | s3-pr751-crlf-true | git clone --no-checkout -c core.autocrlf=true, fetch pull/751/head, checkout pr-751 | Run-Scenario -Id s3 | PASS, PASS, PASS |

Full results table: REPORT.md section 6.

## Raw logs (complete stdout and stderr, unedited)

| File | Bytes | SHA-256 |
|---|---|---|
| logs/03-install-cue-0.15.1.txt | 892 | dc92b986168f8548a66943f6edea0320fe25d6ff5e75db3e395121d90398f1a6 |
| logs/04-install-cue-0.18.0.txt | 394 | e9ab790384552d1a16ab2409ae76ffa561febcf0016aee233447c296118b15c1 |
| logs/05-scenario1-main-autocrlf-true.txt | 1316 | e5d4f85b90951d396521a820cd41b2b2f3ba028691d1d85897ff33f9db6dfcb6 |
| logs/06-scenario2-main-autocrlf-false.txt | 1170 | d566cd289267f909930a251c13dd7d47c2a231778e382ce5fb884bc1f4a3b35a |
| logs/07-scenario3-pr751-autocrlf-true.txt | 1870 | 84213b2f0c3cf61ff3be25258e6b8e1dac8ebb75b1cef010e6deda3c8a027076 |
| logs/08-s1-cuefmtcheck-v0.15.1.txt | 916 | 1214cb2b3464464766d222a89d3be16fdcb5d7c66ceab5c98035cf6c9ea9739d |
| logs/08-s1-cuefmtcheck-v0.18.0.txt | 929 | 0f4ce0615c5a30a74f9dbd644d240e9a32178652bd8d3bbf77a80c3f04b9b4de |
| logs/08-s1-script-hash.txt | 1040 | 7e0673b9f40dfabadba1fe5359a2818b56cc6f9b7fed6c949db01aad8505e175 |
| logs/08-s1-summary.txt | 1600 | 6b3d1c5cb2ef8b9297623d66c4ae471de27f540b8c79f4a3d004d71d4f226185 |
| logs/08-s1-test-global.txt | 139126 | 481893dd3eeab3583d050b6c730083c48dd61512146ca8daa7f9452d0442455d |
| logs/08-s1-tidycheck-v0.15.1.txt | 845 | 518fe0d7224c3cac11298a75a249f886f9d6788c4eef06926a9312db9f57a161 |
| logs/08-s1-tidycheck-v0.18.0.txt | 1006 | 92b93a1e5436b1b26fd1a95746899d54bf7110a9871aad8fd731bbfac548c3a1 |
| logs/08-s2-cuefmtcheck-v0.15.1.txt | 570 | 8be5e4b9512016b1e825f30f2b018b7ace1226c5f3ec4c20dbfab8c4abe3bb6b |
| logs/08-s2-cuefmtcheck-v0.18.0.txt | 857 | 3c4c9a639aaad20d01749ae3ebfe5fd74cdac4926b6e7214b1898150453d7299 |
| logs/08-s2-summary.txt | 1562 | 8ed6e54400ac2a9e20e9ba3a4d250294762e4ab408c0486e723080bd38e47a01 |
| logs/08-s2-test-global.txt | 139768 | b3caf033fca88b793638e4a79476e51fe55a1a622a5f7232adcf2b13e2a17b0c |
| logs/08-s2-tidycheck-v0.15.1.txt | 620 | 0711b59e6901347540bc9392620608a707fac17def9092d934be52a8ef32864a |
| logs/08-s2-tidycheck-v0.18.0.txt | 896 | f3345768115ded867010cc0abd54457c517a9077e2731b57032355e298d0f93f |
| logs/08-s3-cuefmtcheck-v0.15.1.txt | 570 | 5ed87e7c690b37c913f514c9bfa313d9c987c7b36a00122d233ca7e274a67561 |
| logs/08-s3-cuefmtcheck-v0.18.0.txt | 857 | a919a0ca9427e263523f057ad544bc73ad01200da38ba3e3f2e32258aae2919d |
| logs/08-s3-summary.txt | 1560 | c752c7fa8c145919f576a9ff1600ae9fe1aa2989c46b903866f8fd24042a2ffe |
| logs/08-s3-test-global.txt | 139755 | 8c8df1b0bcfb1e5052c0aac9dab9951ed23b017ee9cf6f38787d92e9d6042c18 |
| logs/08-s3-tidycheck-v0.15.1.txt | 620 | fcb3da5515991c81a8cf8bef14ec8f87967370a9fde34efea164110bf975e51a |
| logs/08-s3-tidycheck-v0.18.0.txt | 896 | 4bdd20647c4de9d6148294fb80a263d2b7900372dfdaad29787918780dc0311d |
| logs/cue-version.txt | 422 | b9368257c70fbfc82485143ef081dd0c1ecee3b7d9f5b1b6ecbf2bf6a812740e |
| logs/environment.txt | 62 | 1e514eefcbc99fcbefe47e242834f51a6657c8a13e6c82270d8f00a4d3bd54bf |
| logs/go-version.txt | 72 | 9e1f00e700c57f87a47a1884476d3dd08746f0711380b8be6c815c45cdb981d0 |
| logs/windows-version.txt | 386 | 44cc4b9417c9a3779ef6a974746d3c7c838e6d667a9c273499540331ba7a2914 |

## Scripts

| File | SHA-256 |
|---|---|
| metadata/run-checks.ps1 | 35ee8c15dbc6895d3edc80119e03fe4f342197ef2b71e1bac1af7a0b02022e4c |

## Notes

- Logs written by PowerShell 5.1 Tee-Object / Out-File may be UTF-16; the 08-* check logs were written through cmd and are mostly ASCII with a few NUL bytes.
- Screenshots 03 to 07 and 08 show complete command lines plus results. For the five checks per scenario, the screenshot shows the summary and the raw log holds the full output.
- Screenshot 04 and log 04 record the unexpected change of the global cue (REPORT 3.1).
- The first attempts of stage 3a and stage 4a failed on a relative log path (REPORT 10). Those failures are not in any screenshot.
- The logs and screenshots contain the Windows user name and paths. Review them before sharing publicly.

## Additional runs (16 December 2026, after the main run)

Run in my own PowerShell on the same machine. Both logs were saved by `Tee-Object`, which writes UTF-16. I converted them to UTF-8 so GitHub can show them. The text is unchanged. The hashes below are of the UTF-8 files in this repo.

| Log | Command | What it shows | SHA-256 |
|---|---|---|---|
| `logs/09-sdk-test.txt` | `go run . C:\Users\ipsit\Desktop\gemara-poc\gemara-721-dogfood` in `first-run/sdk-test` | `gemara.SchemaVersion = v1.5.0`. `gemara.Load` accepts a missing required field, a dangling entry id (AR99) and `gemara-version 9.9.9`, and rejects the enum typo and the wrong type. `bundle.Assemble` gives "OK, warnings=0" for a threat pointing at a missing capability. | `2aed91f353ff50d8b7023e85071d530fda948d9b3ff8b1061e86ecfb80172c33` |
| `logs/09-breaking-check.txt` | `make breaking-check` in the `s2-main-crlf-false` clone | Compares `main` against the v1.6.0 baseline and ends with "Backward compatibility check complete." It reports that 33 cross-field conditionals were left out of the OpenAPI projection. I have not checked whether those rules are compared another way. | `dc750d9f8d48582589cd8ff82043f6dfea2477ef4cc47bff91319bc70eb6a585` |
| `logs/09-cue-vet-reject.txt` | `cue vet -c -d '#CapabilityCatalog' github.com/gemaraproj/gemara@v1.6.0` on a copy of `capabilities.yaml` with `metadata.description` removed | `cue vet` rejects it: `metadata.description: incomplete value string`. (The first attempt at this test cut the wrong lines and failed for an unrelated reason. That log was overwritten.) | `d0d9ea74073d6480ebc9df408f8af7c95b3b201a0bffaa83f2b27ad6cfc92582` |
| `logs/09-verify-findings.txt` | `python scripts\verify_findings.py` in `onboarding-chain` (Python 3.13.7, cue v0.15.1) | Ten repository findings, all printed as CONFIRMED on 16 December 2026. Finding 3: the website examples pass on v1.6.0 and `risk-catalog-example.yaml` and `policy-example.yaml` fail on `main`. Finding 8 (the quickstart link returns 404) is a script result. I have not checked it in a browser. | `d28cae6e96ea98368b06963ece7a2cb57dca3b95b160b601ba0188cd58062ab8` |
| `logs/10-run-checks.txt` | `python run_checks.py --ref main` in `onboarding-chain/scripts` (cue v0.15.1, `main` at `dfa12cb965b7`) | With autocrlf=true, `cuefmtcheck`, `tidycheck` and `test` fail. With autocrlf=false all three pass. It wrote `onboarding-chain/artifacts/07-evaluation-log.yaml`. | `23a87996a4db851f62d7fa44aecae65d467987937aaee3009de012748f734871` |

No screenshots were saved for these five runs.
