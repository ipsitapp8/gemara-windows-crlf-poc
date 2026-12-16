# go-gemara chain (draft)

One feature of go-gemara followed from capability to evaluation log.
Drafted with AI assistance. Not reviewed by maintainers.

| File | What it says |
|---|---|
| 01-capability-catalog.yaml | go-gemara can assemble a bundle with referenced dependencies |
| 02-threat-catalog.yaml | A dangling entry reference assembles with no warning |
| 03-control-catalog.yaml | Candidate control: assembly must report it |
| 04-evaluation-log.yaml | Result Failed, from the 16 December SDK run |

All four pass `cue vet` against Gemara v1.6.0.
go-gemara commit: 3ef3eef. The `start` time is the save time of the SDK test log.

I reran the SDK test myself on 17 December 2026 (`first-run/sdk-test`): the `CAP77` case printed `OK` with `warnings=0`.
