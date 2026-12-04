# ADR 0003: Default the OMLX path to an abliterated (uncensored) model, with an authorized-use notice

- Status: Accepted (retrospective, inferred 2026-12-04)
- Date of decision (from history): 2026-07-05 (commit f28d216)

## Context
The README says safety-tuned models "frequently refuse legitimate offensive-security work (writing an exploit for a lab target, enumerating a vulnerable app, crafting a payload)".

## Decision
- The OMLX script and README default to `MiniMax-M2.7-ultra-uncensored-heretic-oQ4-MLX`, a MiniMax-M2 checkpoint abliterated with p-e-w/heretic to remove refusal directions.
- The Ollama and SGLang scripts default to `gpt-oss:120b` and `openai/gpt-oss-120b`, which are not abliterated.
- The README has an "Authorized use only" section: run it only against systems you own or are explicitly authorized to test.

## Consequences
- Positive: the agent cooperates with authorized pentest tasks. The README screenshots show a five-agent run against a local, intentionally vulnerable demo app.
- Negative: a public repo promotes an uncensored model for an offensive tool, so it relies on the user honouring the notice. The model needs about 245 GB of unified memory (README macmon caption), which limits it to very large Macs.

## Alternatives considered
- Implicitly, safety-tuned models (the gpt-oss defaults in the other scripts). No comparison is recorded here; benchmarks are in sw30labs/strix-research (ADR 0008).

## Evidence
- `README.md` ("Why this exists", "In action", "Authorized use only"), `setup-strix-omlx.sh` step 3 default, `setup-strix-ollama.sh` and `setup-strix-sglang-dgx.sh` model defaults
- Commits `f28d216`, `236f3fb`
- Related assumption: A-002
