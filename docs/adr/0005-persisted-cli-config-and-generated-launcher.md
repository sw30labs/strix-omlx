# ADR 0005: Interactive setup that writes ~/.strix/cli-config.json, plus a generated run-strix.sh launcher

- Status: Accepted (retrospective, inferred 2026-12-04)
- Date of decision (from history): 2026-07-05 (commit f28d216)

## Context
Strix reads `STRIX_LLM`, `LLM_API_BASE` and `LLM_API_KEY` from the environment.

## Decision
- Setup prompts for the URL, API key (OMLX only) and model name, with defaults (`read -p`). It strips a trailing slash, lists the served models (`GET /models`), and offers "Continue anyway?" when the server isn't reachable.
- It writes the three variables to `~/.strix/cli-config.json` under `env`, overwriting any existing file. The API key is stored there in plain text (the OMLX default `test` is a local dev key).
- It generates `run-strix.sh`, which activates `.strix-venv`, `eval`s `export` lines built from the JSON by an inline Python snippet, and runs `strix "$@"`. The generated file is also committed and is byte-identical to the heredoc in the scripts.

## Consequences
- Positive: setup happens once, and later runs are a single command. Switching backends just means re-running a different setup script.
- Negative: there is one global config per user, so the last setup run wins. `eval` of unescaped values means a value containing quotes would break the launcher, which is acceptable for a local, self-written config (inferred). Committing a generated file means it can drift from the generator.

## Alternatives considered
- None recorded.

## Evidence
- `setup-strix-omlx.sh` steps 2, 3, 5 and 6, `run-strix.sh`, `README.md` "Quick start" steps 2-6
- Commit `f28d216`
- Related assumptions: A-003, A-007
