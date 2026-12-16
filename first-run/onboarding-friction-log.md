# Newcomer friction log (issue #721 slice)

Only entries with evidence from this PoC. "Tracked" means an open issue already covers it; do not file a duplicate. Evidence labels: **[run]** observed in a saved run; **[source]** read in source, not run; **[untested]**.

## Friction entries

| # | What happened | Evidence | Category | Already tracked? | Doc problem or my misunderstanding? |
|---|---|---|---|---|---|
| 1 | On a Windows checkout with `core.autocrlf=true`, `make test`, `make tidycheck` and `make cuefmtcheck` fail before any change. | `evidence/exp1-*.log`, `exp2-*.log`; eol tables [run] | Tooling / environment | gemara#721; fix proposed in #751 (open, unreviewed) | Genuine: reproduced with a control. |
| 2 | CONTRIBUTING.md tells contributors to run `make cuefmtcheck`, `make lintcue` and `make test`. It does not mention `make tidycheck`, yet CI runs it through the `validate-cue` action. | CONTRIBUTING.md lines 35, 70, 71; `.github/actions/validate-cue/action.yml` [source] | Documentation | Partly (#717 covers missing prerequisites) | Verified by reading; I had assumed `tidycheck` was documented. |
| 3 | A current `cue` (v0.18.0) fails `tidycheck` and `cuefmtcheck` on a clean LF checkout. CI uses v0.15.1 and the website tutorial installs v0.15.4. | Experiment 1 [run]; `action.yml` default `v0.15.1`; tutorial text [source] | Documentation / tooling | gemara#666 | Genuine; I did not run the tutorial under v0.15.4. |
| 4 | `#EvaluationLog` rejects a `title` field that the catalogs have. | `cue vet` error `title: field not allowed` [run] | Schema | No, and may be intended | My misunderstanding. Not a finding. |
| 5 | `cue vet` against the release v1.6.0 and against unreleased main disagree on one case: an evidence `source.reference-id` not declared in `mapping-references`. The tutorial validates against the release. | boundary table row 11 [run] | Specification / tooling | Related: gemara#584 | Needs a maintainer view; may be expected between releases. |
| 6 | I wrote `url: "file:./capabilities.yaml"`. `cue vet` accepted it; `bundle.Assemble` failed to fetch it on Windows. `file://./capabilities.yaml` works. | boundary table rows 14-15; `sdk-test/results.txt` [run] | Authoring / tooling | Related, not identical: go-gemara#165 (`file:///C:/...` on Windows), #93 (relative `file://` resolution) | Mostly my misunderstanding: the project examples use `https://`. The schema accepts any scheme, so nothing warned me. |
| 7 | An enum typo (`state: Drfat`) under `cue vet` reports `conflicting values "Active" and "Drfat"`, naming the default instead of the allowed set. `gemara.Load` names the valid values. | `cue vet` output [run]; `Load` error text [run] | Tooling (CUE message) | No | Observation only; impact on newcomers unmeasured. |
| 8 | Each stage checks something different, and no stage checked that an entry id exists in the file it points to (table below). | boundary table [run] and [source] | Specification | gemara#584 (reference integrity); go-gemara#130 (forward compatibility); go-gemara migration notes say `Load` ignores unknown fields on purpose | Existing, documented-in-source limitations. Not new bugs. |

## Validation boundary (condensed; full table with evidence labels in `evidence-report.md`, Part 5)

| Case | CUE v1.6.0 | `gemara.Load` | `bundle.Assemble` |
|---|---|---|---|
| Unknown field | Rejects [run] | **Accepts and drops it** [run] | [untested] |
| Missing required field | Rejects [run] | **Accepts** [run] | [untested] |
| Invalid enum value | Rejects [run] | Rejects, lists valid values [run] | [untested] |
| Wrong type | Rejects [run] | Rejects [run] | [untested] |
| `gemara-version` string (`9.9.9`) | **Accepts** [run] | **Accepts**; not compared with `SchemaVersion` [run, source] | Ignores artifact's value [source] |
| Dangling `entry-id` (`AR99`, `CAP77`) | **Accepts** [run] | **Accepts** [run, AR99] | Not followed (log) / **accepts silently** (threat, `CAP77`) [run] |
| Aggregate `Passed` over `Failed` | **Accepts** [run] | **Accepts** [run] | n/a |
| Wrong evidence digest | **Accepts** [run] | [untested] | n/a |
| Evidence source `reference-id` undeclared | **Accepts** (release) / rejects (unreleased main) [run] | [untested] | [untested] |
| `imports.reference-id` not declared | **Accepts** [run] | n/a | **Silently skipped**, no warning [run] |
| Reference to a missing file | n/a | n/a | **Errors** [run] |
| Which references are followed | n/a | n/a | `extends` and catalog `imports` only [source]; control-to-threat and log-to-control links **not** followed (`imports=[]`) [run] |

What did resolve [run]: threat catalog to capability catalog, via `imports` plus a `file://./` URL. The manifest records `threats.yaml` depending on `capabilities.yaml`.

## One improvement worth proposing (needs mentor approval)
Add one short paragraph to the newcomer path (CONTRIBUTING.md or the tutorial) stating the CUE version CI uses, that `make tidycheck` is part of the checks, and what `cue vet` does and does not check compared with `Load` and `Assemble`. Entries 2, 3 and 8 support it. Entries 1, 3 and 8 are already tracked, so a PR should link #666, #717, #584 and go-gemara#130 and not duplicate them. Entry 6 is a documentation question about which URL schemes `bundle.Assemble` accepts, to ask the mentors before proposing anything.
