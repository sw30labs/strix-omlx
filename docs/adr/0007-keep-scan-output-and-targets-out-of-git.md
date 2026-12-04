# ADR 0007: Keep scan output, local targets and raw screenshots out of git

- Status: Accepted (retrospective, inferred 2026-12-04)
- Date of decision (from history): 2026-07-05 (commit f28d216)

## Context
Strix runs produce findings about targets, and the demo target is a local vulnerable app.

## Decision
- `.gitignore` excludes `strix_runs/` ("may contain findings, keep local"), `ebanking/` ("Demo target app (local testing only)"), `screenshots/` (local screenshots), `.strix-venv/` and OS/Python cruft.
- Only curated, annotated screenshots are committed, under `assets/` (ADR 0008).

## Consequences
- Positive: findings and the vulnerable demo app are never published from this public repo.
- Negative: no run artefacts are kept here, so runs can't be reproduced from this repo. Results live in strix-research instead.

## Alternatives considered
- None recorded.

## Evidence
- `.gitignore` (with comments), `README.md` "In action" (`/workspace/ebanking`)
- Commit `f28d216`
- Related assumption: A-008
