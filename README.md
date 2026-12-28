# basswood

Agent skills that run locally — decisions, checks, and workflows a coding agent
can invoke, served by models on your own machine.

The first skill, **`basswood`**, routes a decision to [H2O Lightning 4B](https://huggingface.co/h2oai/h2o-lightning-4b-gguf),
a small decision model served by llama-server. When an agent is mid-task it asks
the model a typed question (`choice`, `noul`, or `score`) and gets back
probabilities and a confidence — no cloud API, no chat, just an answer.

## Use the basswood skill

In a coding agent that reads `skills/` (OpenCode, Claude Code, …), invoke it as
`/basswood`, or just ask it to make a decision. The skill's workflow:

1. `scripts/ensure_llama.sh` — installs llama.cpp if `llama-server` is missing.
2. `scripts/eval_context.sh` — evaluates this machine and prints the context size
   the model should run at (tiered off free memory; never a hardcoded value).
3. Start or health-check the server:

   ```sh
   llama-server --models-preset skills/basswood/preset.ini -c $(scripts/eval_context.sh)
   ```

4. Send a decision request to the `/v1/systemone` endpoint:

   ```sh
   curl http://localhost:8080/v1/systemone -H 'Content-Type: application/json' -d @request.json
   ```

The full request/response format lives in [`skills/basswood/SKILL.md`](skills/basswood/SKILL.md).

## Requirements

- llama.cpp build **11773+** (older builds can't load these GGUF files) — or let
  `scripts/ensure_llama.sh` install it for you.
- ~3 GB of free memory for the default `Q4_K_M` quantization (2.71 GB, ~99.2%
  answer parity with BF16). Swap the preset's `hf-repo` tag for `IQ3_XXS` on a
  smaller box, or `Q8_0` (99.9% parity) where there's room.

## Repo layout

```
skills/basswood/SKILL.md        The skill: workflow, request format, answer handling.
skills/basswood/preset.ini      llama-server model preset (--models-preset).
scripts/ensure_llama.sh     Installs llama.cpp when llama-server is missing.
scripts/eval_context.sh     Prints the context size this machine should serve at.
scripts/lint-skills-structure.sh   Lints skills/* folders.
tests/test_structure.sh     Structure assertions.
AGENTS.md                  Contributor-facing notes (rules, conventions).
```

## Development

```sh
scripts/lint-skills-structure.sh && tests/test_structure.sh
```

Everything is POSIX `sh`; no build step. See `AGENTS.md` for contribution rules.