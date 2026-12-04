# ADR 0001: Ship a thin set of setup scripts around upstream Strix, not a fork

- Status: Accepted (retrospective, inferred 2026-12-04)
- Date of decision (from history): 2026-07-05 (commit f28d216)

## Context
Pedro wanted to run the open-source autonomous security-testing agent Strix (usestrix/strix) against local models instead of a hosted frontier model.

## Decision
- The repo contains no Strix code. It holds three setup scripts, a launcher, a README and screenshots. Strix is installed from PyPI (`strix-agent`) at setup time.
- The README says plainly: "This repository is **not** Strix ... All the real work ... is usestrix/strix (Apache-2.0)". It asks readers to support upstream.
- The license is Apache-2.0 (initial commit `8dd046f`), described in the README as "matching upstream Strix".

## Consequences
- Positive: there is nothing to keep in sync with upstream, and the wrapper stays small and easy to audit.
- Negative: behaviour depends on whatever Strix version PyPI serves at install time (see ADR 0006). Upstream changes to config keys such as `STRIX_LLM`, `LLM_API_BASE` and `LLM_API_KEY` would break the wrapper silently.

## Alternatives considered
- None recorded. Forking or vendoring Strix is not discussed.

## Evidence
- `README.md` (intro, "License"), `LICENSE`, `setup-strix-omlx.sh` step 4 (`pip install strix-agent`)
- Commits `8dd046f`, `f28d216`
- Related assumption: A-001
