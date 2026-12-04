# ADR 0006: Isolated per-checkout virtualenv, unpinned Strix install, and fail-fast prerequisite checks

- Status: Accepted (retrospective, inferred 2026-12-04)
- Date of decision (from history): 2026-07-05 (commit f28d216)

## Context
Strix needs Python 3.12+ and runs each agent in a Docker sandbox (`usestrix/strix-sandbox`, shown in a README screenshot).

## Decision
- The scripts probe `python3.14`, `python3.13`, `python3.12` and `python3` in that order, and require version 3.12 or higher plus a working `venv`. They require `docker info` to succeed, and exit with an install hint otherwise.
- They create `.strix-venv/` next to the scripts (git-ignored), upgrade pip and run `pip install strix-agent` without a version pin.
- `set -euo pipefail` is set in all scripts.

## Consequences
- Positive: nothing is installed system-wide, and missing prerequisites are reported before any install.
- Negative: an unpinned install makes setups non-reproducible and exposed to upstream breaking changes or a compromised release (A-003). The version check `major >= 3 && minor >= 12` would wrongly reject a future Python 4.x below minor version 12 (cosmetic).

## Alternatives considered
- None recorded (e.g. pipx, uv, or a pinned version).

## Evidence
- `setup-strix-*.sh` step 1 and step 4, `.gitignore` (`.strix-venv/`), `README.md` prerequisites, `assets/docker-strix-sandbox-container.png` (per its README caption)
- Commit `f28d216`
- Related assumption: A-003
