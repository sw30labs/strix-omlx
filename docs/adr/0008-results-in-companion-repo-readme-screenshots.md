# ADR 0008: Benchmarks live in the companion repo strix-research; this README shows curated screenshots only

- Status: Accepted (retrospective, inferred 2026-12-04)
- Date of decision (from history): 2026-07-05 (commits 398a76a, 236f3fb, b623b9f)

## Context
The wrapper needed to demonstrate that the local setup works without turning into a results repository.

## Decision
- The README points to sw30labs/strix-research for "model comparisons, run results, and analysis".
- Six annotated PNG screenshots under `assets/` (about 1.2 MB in total) show: agent spawning, an agent finding an SQL-injection sink in the demo app, the Docker sandbox, the OMLX dashboard (about 89% prompt-cache efficiency), macmon on the M3 Ultra (about 245 GB resident, GPU 96%, about 132 W), and the Strix model badge.

## Consequences
- Positive: the wrapper stays small, and the screenshots act as visual proof of an end-to-end local run.
- Negative: binary images take up most of the repo size. The screenshots record one specific run (2026-07-05) and may go stale as Strix or OMLX UIs change.

## Alternatives considered
- None recorded.

## Evidence
- `README.md` (callout, "In action", "Related & acknowledgements"), `assets/*.png` (reviewed through their README captions; binary content not inspected)
- Commits `398a76a`, `236f3fb`, `b623b9f`
- Related assumption: A-008
