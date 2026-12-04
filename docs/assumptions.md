# Assumptions register

Added 2026-12-04 by the nightly ADR steward (retrospective, from `main` at `b623b9f`). It lists the assumptions behind the ADRs in `docs/adr/`, including rationale the steward inferred.

| ID | Assumption | Why needed | Evidence / source | How to verify | Confidence | Status |
|---|---|---|---|---|---|---|
| A-001 | Wrapping instead of forking was chosen to avoid maintaining Strix code (inferred). | ADR 0001's rationale is only implied. | `README.md` "This repository is not Strix" | Ask Pedro | medium | open |
| A-002 | Publishing a public repo that defaults to an abliterated model for an offensive tool was a deliberate, accepted choice, mitigated by the authorized-use notice. | ADR 0003. | `README.md` "Why this exists", "Authorized use only" | Pedro confirms | medium | open |
| A-003 | Leaving `strix-agent` unpinned is intentional (always latest), not an oversight. | ADR 0006; it affects reproducibility and supply-chain exposure. | `setup-strix-*.sh` (`pip install strix-agent`) | Ask Pedro; consider pinning a known-good version | low | open |
| A-004 | The Ollama path works with LiteLLM's `ollama/` prefix and a `/v1` base URL, even though the script comment says `openai/`. | ADR 0002. | `setup-strix-ollama.sh` (comment vs `LITELLM_MODEL="ollama/$MODEL_NAME"`) | Run the Ollama setup and a short Strix task | low | open |
| A-005 | The `curl -s` connection check is only meant to test reachability; detecting auth/HTTP errors was not a goal. | ADR 0002. | `setup-strix-*.sh` step 2 (no `-f`) | Point OMLX setup at a server with a wrong key and observe | medium | open |
| A-006 | Three duplicated scripts were preferred to a shared library for readability and copy-paste use (inferred). | ADR 0004. | Pairwise diffs of `setup-strix-*.sh` | Ask Pedro | low | open |
| A-007 | Committing the generated `run-strix.sh` is intentional, so the launcher is visible before setup. | ADR 0005. | `run-strix.sh` is identical to the heredoc in the setup scripts | Ask Pedro whether it should be git-ignored | low | open |
| A-008 | sw30labs/strix-research is the system of record for Strix run results and benchmarks. | ADRs 0007/0008. | `README.md` callout and "Related" section | Check strix-research contents | high | open |
| A-009 | The OMLX default key `test` is a local-only dev key, so storing it in plain text in `~/.strix/cli-config.json` is acceptable. | ADR 0005. | `setup-strix-omlx.sh` ("OMLX local dev key") | Pedro confirms OMLX isn't exposed beyond localhost | medium | open |
| A-010 | The scripts were last validated against Strix/OMLX as of 2026-07-05. Nothing has changed on `main` since. | All ADRs; behaviour depends on upstream. | Git log (last commit `b623b9f`, 2026-07-05) | Re-run `setup-strix-omlx.sh` against the current Strix release | high | open |
