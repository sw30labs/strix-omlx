# ADR 0002: Reach local inference servers through their OpenAI-compatible APIs via LiteLLM routing

- Status: Accepted (retrospective, inferred 2026-12-04)
- Date of decision (from history): 2026-07-05 (commit f28d216)

## Context
Strix selects its model through LiteLLM. The local servers Pedro uses (OMLX on Apple Silicon, SGLang on a DGX, Ollama) all expose OpenAI-compatible `/v1` endpoints.

## Decision
- The OMLX and SGLang paths set `STRIX_LLM=openai/<model>` and `LLM_API_BASE=<server>/v1`. OMLX is the primary path, with default `http://127.0.0.1:8000/v1` and a Bearer API key (default `test`). SGLang defaults to `http://localhost:30000/v1` with key `dummy`.
- The Ollama path uses LiteLLM's `ollama/<model>` prefix with `LLM_API_BASE=http://localhost:11434/v1` and key `dummy`. Its comment above the code still says Ollama "uses the openai/ prefix".
- The README gives the stated reason for running locally: "your targets, prompts, and findings never leave your machine".

## Consequences
- Positive: one integration pattern covers three backends. Target data stays on the host.
- Negative: the Ollama comment and code disagree. Whether LiteLLM's `ollama/` provider works with a `/v1` base URL is unverified (A-004). The connection check (`curl -s` without `-f`) treats any HTTP response as "responding", including 401 (A-005).

## Alternatives considered
- Hosted frontier models, which are Strix's normal mode, were rejected for data-locality reasons (README "Why this exists"). No other routing options are recorded.

## Evidence
- `setup-strix-omlx.sh` (steps 2 and 5), `setup-strix-sglang-dgx.sh`, `setup-strix-ollama.sh` (`LITELLM_MODEL="ollama/$MODEL_NAME"` and its comment), `README.md` ("Why this exists", "What you get")
- Commit `f28d216`
- Related assumptions: A-004, A-005
