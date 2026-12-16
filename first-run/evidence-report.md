# Evidence report: modelling gemaraproj/gemara#721 with Gemara artifacts

Date: 2026-12-16. Machine: Windows 11, PowerShell 5.1, Git for Windows, Go 1.26.2, `make` from Chocolatey.
Status: draft for mentor review. All artifacts carry `draft: true`. The control is `state: Draft` because it exists only in gemaraproj/gemara PR #751, which is open and unreviewed.

Evidence labels used below: **[run]** = observed in a run saved in this folder; **[source]** = read in the go-gemara or gemara source, not run; **[untested]** = not tested.

## Who ran what
The reproduction scripts (`../reproduce-721.ps1`, `../reproduce-721-cue-v0.15.1.ps1`) were reviewed by the author. The runs were executed by an AI coding assistant on the author's machine, so the evaluation logs name the author as `Software Assisted`. The author should re-run them personally before stating "I reproduced this".

## Part 1. The #721 experiment

### Setup
| Scenario | Commit | Local `core.autocrlf` |
|---|---|---|
| main | `879a71c11046acd87db13dc9e98db5a1d29d06fd` | true |
| PR #751 head | `5d075b6062d7d7bd3df99e9e0fd67f9d4e326f51` (merge-base = main `879a71c`) | true |
| main (control) | `879a71c11046acd87db13dc9e98db5a1d29d06fd` | false |

Experiment 1 used the installed CUE v0.18.0 (only `make test` is interpretable). Experiment 2 used a private CUE v0.15.1, the version in CI's `validate-cue` action, for `tidycheck` and `cuefmtcheck`, run twice on the same machine.

### Results [run]
| Check | CUE | main, autocrlf=true | PR #751, autocrlf=true | main, autocrlf=false |
|---|---|---|---|---|
| `make test` | 0.18.0 | Fail (only `TestGoldenDocument`) | Pass | Pass |
| `make tidycheck` | 0.15.1 | Fail | Pass | Pass |
| `make cuefmtcheck` | 0.15.1 | Fail | Pass | Pass |
| `make tidycheck`, `make cuefmtcheck` | 0.18.0 | Fail | Fail | Fail |

`git ls-files --eol` on `controlcatalog.cue`, `cue.mod/module.cue` and the CLI golden file: `w/crlf` on main with autocrlf=true; `w/lf` with `attr/text eol=lf` on PR #751; `w/lf` on the control.

### What this supports
- On this machine, in fresh clones, CRLF on disk is the only variable that changes the outcome of the three checks once the CUE version matches CI. The control rules out network and tool causes.
- PR #751's `.gitattributes` made all three pass in a fresh clone.
- With CUE v0.18.0, `tidycheck` and `cuefmtcheck` fail for every checkout (gemaraproj/gemara#666). That is a separate, already-tracked problem that hid the CRLF effect in experiment 1.

### Limits
- One machine. The CUE v0.15.1 runs are a repeat, not independent confirmation.
- Fresh clones only. An existing CRLF checkout was not tested, and #751 does not claim to cover it.
- No Windows CI job exists or was run.
- Why CUE flags each of the 18 files was not inspected byte by byte.
- `make test` ran with CUE v0.18.0 installed; the Go tests do not call the `cue` binary, but that was not separately verified.

## Part 2. The artifacts

| File | Layer | Purpose |
|---|---|---|
| `capabilities.yaml` | 2 | CAP01 run checks on a fresh checkout; CAP02 CI runs them (Ubuntu). |
| `threats.yaml` | 2 | THR01 CRLF conversion breaks byte-comparing checks. Maps to CAP01 only. |
| `control-catalog.yaml` | 2 | CTRL01, `state: Draft`. AR01 `.gitattributes` rule; AR02 `w/lf`; AR03 checks pass. |
| `evaluation-log-main.yaml` | 5 | Baseline: AR01-AR03 Failed on main. |
| `evaluation-log-pr751.yaml` | 5 | AR01-AR03 Passed on PR #751's head. |
| `evidence/*.log` | | Unmodified copies of the three transcripts, cited by sha256 digest and line number. They contain the author's local Windows user path; review before publishing. |
| `sdk-test/` | | Go program and `results.txt` for Part 4. |

Two evaluation logs, not one: an `#EvaluationLog` has a single `target`, so before and after need separate logs. This is a modelling choice for the mentors.

### Change since the first version: `mapping-references` URLs
All nine `url: "file:./..."` values were changed to `file://./...` (threats, control catalog, both logs; the logs' evidence URLs too). Reason: `cue vet` accepts both forms, but go-gemara's `fetcher.URI` reads `file:./x` as a bare relative filename and fails to open it on Windows, while `file://./x` resolves against `BasePath` [run, Part 4]. The project's own how-to examples use `https://` URLs, so this PoC's `file://` form has no project precedent; it is an authoring choice for mentor review.

### Artifact hashes (sha256)
| File | Before URL change | After URL change (current) |
|---|---|---|
| `capabilities.yaml` | `d3845b2922d7c780...` | `d3845b2922d7c780d8b0e601ae9c26fcb3da4df04ed1858416f2b75586f8a4d8` (unchanged) |
| `threats.yaml` | `e8385c77cb5f724c...` | `fc0ebd22de2a7a8ed7ecd2091b1e721287a22c9c18778dd16dd47f12ce20f4bd` |
| `control-catalog.yaml` | `285ffb8eb0bb44bc...` | `c1642c95c8f45737fa2eeaa521012b927a8f1254931a2cd0936839a3cab7281b` |
| `evaluation-log-main.yaml` | `3d6cf3893bc181d7...` | `3490c3dcd99e7575dc2a660ec0cac46941a4d8f5eba299a6a71d5a7aa90cefe7` |
| `evaluation-log-pr751.yaml` | `a69c904ef407a585...` | `213b2cedfa4e8bfae4d7a08166ffbfce0812dc41e346a143963b4a6901cbeea1` |

The three evidence logs are byte-identical to the originals (`cmp` checked) and keep their digests: `f37b540f...` (exp1), `d4289bf6...` (exp2), `7dfbc734...` (exp2 repeat). The evaluation logs cite those digests, so the URL change does not invalidate them.

## Part 3. Schema validation [run]
`cue vet -c -d <definition> github.com/gemaraproj/gemara@v1.6.0 <file>`: all five artifacts exit 0 under CUE v0.18.0 and v0.15.1, after the URL change. They also exit 0 against the unreleased schema in the local gemara clone (branch `fix/gitattributes-lf-endings`, whose schema files equal main's at `879a71c`).

## Part 4. Go SDK: `gemara.Load` and `bundle.Assemble` [run]
Program: `sdk-test/main.go`. Output: `sdk-test/results.txt`. Used go-gemara `3ef3eef13de6d2a2ebd5c4a24bb95cb88f1c668a` (local main, `SchemaVersion = "v1.5.0"`), Go 1.26.2, `fetcher.URI{BasePath: <artifact folder>}`. The artifacts declare `gemara-version: "1.6.0"`.

- All five artifacts load. Every scalar value in each source file was found in the decoded struct (values only; a dropped key whose value appears elsewhere would not be seen).
- `bundle.Assemble(threats.yaml)`: resolves `capabilities.yaml` as an import; the manifest shows `threats.yaml` depends on `capabilities.yaml`. **This is the only dependency in the chain that Assemble resolves.**
- `bundle.Assemble(control-catalog.yaml)` and both evaluation logs: succeed with `imports=[]`. Their `mapping-references` (control to threats; log to control catalog and evidence) are **not** fetched.

## Part 5. Validation-boundary table

Test edits were made in scratch copies and are not saved here except through `sdk-test/main.go`. "n/a" means the stage has no such concept for that case.

| # | Case | CUE v1.6.0 release | CUE unreleased main | `gemara.Load` | `bundle.Assemble` |
|---|---|---|---|---|---|
| 1 | Unknown field (top-level or nested) | **Rejects** (`field not allowed`) [run, control catalog, top-level] | [untested] | **Accepts and drops** (marker value absent from decoded output) [run] | [untested] |
| 2 | Missing required field (`metadata.description`) | **Rejects** [run] | **Rejects** [run] | **Accepts** [run] | [untested] |
| 3 | Invalid enum (`state: Drfat`; `result: Maybe`) | **Rejects** [run] | `result: Maybe` rejects [run]; `Drfat` [untested] | **Rejects** both, naming valid values [run] | [untested] |
| 4 | Wrong type (`version: [1]`) | **Rejects** [run] | **Rejects** [run] | **Rejects** [run] | [untested] |
| 5 | Schema-version string `gemara-version: "9.9.9"` | **Accepts** [run] | [untested] | **Accepts** [run]; no comparison with `SchemaVersion` [source] | Does not read it; version comes from the caller's `Manifest` [source] |
| 6 | Dangling `entry-id` in an evaluation log (`CTRL01.AR99`) | **Accepts** [run] | **Accepts** [run] | **Accepts** [run] | Not followed [run] |
| 7 | Requirement `reference-id` differs from its control's | **Rejects** [run] | **Rejects** [run] | [untested] | n/a |
| 8 | Executed assessment without `start` | **Rejects** [run] | **Rejects** [run] | [untested] | n/a |
| 9 | Log `result: Passed` over all-`Failed` assessments | **Accepts** [run] | **Accepts** [run] | **Accepts** [run] | n/a |
| 10 | Wrong evidence `digest` | **Accepts** [run] | **Accepts** [run] | [untested] | n/a |
| 11 | Evidence `source.reference-id` not in `mapping-references` | **Accepts** [run] | **Rejects** [run] | [untested] | [untested] |
| 12 | Threat points at nonexistent entry `CAP77` | **Accepts** [run] | [untested] | [untested; same decode path as row 6] | **Resolves the file, accepts, no warning** [run] |
| 13 | `imports.reference-id` not declared in `mapping-references` | **Accepts** [run] | **Accepts** [run] | n/a | **Silently skipped**: `imports=[]`, no warning [run]; `continue` in `enqueueRefs` [source] |
| 14 | `url` form `file:./x.yaml` | **Accepts** [run, earlier version of the artifacts] | **Accepts** [run, earlier version of the artifacts] | n/a | **Fetch error**; read as a bare filename [run] |
| 15 | `url` form `file://./x.yaml` | **Accepts** [run] | **Accepts** [run] | n/a | **Resolves** against `BasePath` [run] |
| 16 | `url` points at a missing file | n/a | n/a | n/a | **Error** [run] |
| 17 | Reference with no `url` and no artifact with that `metadata.id` in the set | n/a | n/a | n/a | **Error** (`unmatched mapping-reference`) [run] |
| 18 | Which references does Assemble follow? | n/a | n/a | n/a | `extends` and catalog-style `imports` only [source: `catalogRefIDs`, `policyRefIDs`]; confirmed by `imports=[]` for the control catalog and both logs [run] |
| 19 | Entry-level mappings overall | **No stage checked that an entry id exists in the file it points to** (rows 6, 12). | | | |

### Differences between the v1.6.0 release and unreleased main observed
Only one: row 11. Evidence `source.reference-id` must be declared in `metadata.mapping-references` on the unreleased schema (`_evidenceSourceDeclared` in `evaluationlog.cue`) and is not checked by v1.6.0 [run]. Rows 2, 3 (`Maybe`), 4, 6-10 behaved the same on both where both were run. The tutorial validates against the published v1.6.0 module.

### What to conclude, and what not to
- These are known, deliberate or already-tracked behaviours, not new bugs: the go-gemara migration notes say `Load` ignores unknown fields and that strict consumers should validate separately; "strict schema validation belongs to `cue vet`" (`docs/dev/`); forward compatibility is go-gemara#130; reference integrity is gemara#584, whose text lists "unchecked mapping-reference aliases" and says cross-artifact checks are still being designed.
- A newcomer gets different guarantees from each stage, and nothing in this PoC found a stage that checks entry-level references across files.
- I did not read the whole of the website's SDK documentation, so "the docs do not explain this" is not established; only that the two pages I read (the tutorial and `how-to/export-oscal`) do not.

## Remaining limitations
- go-gemara was tested at its local `main` (`3ef3eef`), not at a tagged release. The website how-to pins `v0.12.0`; latest release is `v0.13.0`.
- Rows marked [untested] are blanks, not "accepts".
- `Load` was compared by scalar values, not by keys.
- One machine, one OS, one run per case.
- The control remains `Draft`; PR #751 is open and unreviewed. No existing-checkout test, no Windows CI.
- Open modelling questions for mentors: is a hand-written evaluation log valid evidence; is a `Draft` control for an unmerged PR the right model; AR03 depends on the CUE version used.
