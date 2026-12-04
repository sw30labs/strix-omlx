# ADR 0004: One standalone setup script per backend (copy-and-adapt, no shared library)

- Status: Accepted (retrospective, inferred 2026-12-04)
- Date of decision (from history): 2026-07-05 (commit f28d216)

## Context
There are three target hosts: an Apple-Silicon Mac (OMLX), a Linux host running Ollama, and an NVIDIA DGX Spark (SGLang).

## Decision
- `setup-strix-omlx.sh`, `setup-strix-ollama.sh` and `setup-strix-sglang-dgx.sh` are separate scripts of about 210-225 lines, with the same six-step structure. They differ only in host checks (sysctl vs nvidia-smi), install hints (brew vs apt/systemctl), endpoint and key handling, model default, LiteLLM prefix and closing messages. A `diff` of the files shows this.
- The OMLX script is the most refined: it uses `except Exception` instead of a bare `except`, explains Docker's role, and sends a Bearer auth header.

## Consequences
- Positive: each script is self-contained and readable, and runs with a single command on its host.
- Negative: fixes have to be applied three times. The scripts have already drifted (bare `except:` in two of them, and the Ollama comment/code mismatch in ADR 0002).

## Alternatives considered
- None recorded.

## Evidence
- The three `setup-strix-*.sh` files (pairwise diffs), `README.md` "What you get" table
- Commit `f28d216`
- Related assumption: A-006
