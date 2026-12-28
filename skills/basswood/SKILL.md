---
name: basswood
description: Route a decision to the local H2O Lightning 4B decision model via llama-server's /v1/systemone endpoint. Use when an agent must decide (routing, classification, scoring, yes/no), or when the user types /basswood.
---

# basswood

Decisions are made by H2O Lightning 4B, a small decision model served locally by
llama-server. The model does not chat: it answers typed questions with
probabilities. Two artifacts drive everything here:

- `preset.ini` (this folder): the llama-server flags for the model, loaded with
  `--models-preset`.
- The `/v1/systemone` endpoint: the only endpoint that answers decisions.

Scripts live in the repo's `scripts/` directory; run them from the repo root.

## Decide

When a decision is needed, make sure llama.cpp is installed, evaluate this
machine's context size, then build one `/v1/systemone` request and send it.

### 1. Make sure llama.cpp is installed

```sh
scripts/ensure_llama.sh
```

Exits 0 when `llama-server` is on PATH. If it is missing, the script installs
llama.cpp: `brew install llama.cpp` when Homebrew is available, otherwise the
llama.app installer (`curl -LsSf https://llama.app/install.sh | sh`).

### 2. Evaluate this machine's context size

```sh
scripts/eval_context.sh
```

Echoes the context size (a token count) this machine should serve the decision
model at, derived from memory free at launch — never a hardcoded value. Tiers:
40960 (the model card's measured config) when ~12 GB are free after the model's
~2.7 GB footprint, down to 4096 on a small box. Pass the result to llama-server
with `-c`; CLI flags win over the preset.

### 3. Check the server

`GET http://localhost:8080/health` — a 200 means llama-server is up with the
model loaded. If it is not up, start it with the preset plus the evaluated
context size:

```sh
llama-server --models-preset skills/basswood/preset.ini -c $(scripts/eval_context.sh)
```

Requires llama.cpp build 11773 or later; older builds cannot load these files.
On a low-VRAM machine the `-c` value drops automatically; to trade model size for
VRAM instead, swap the `hf-repo` tag in `preset.ini` for `IQ3_XXS`, or `Q8_0`
(99.9% parity) where there is room.

### 4. Format the decision as a systemone request

Every question is typed. Pick a type per question:

| Type | Use | Answer |
| --- | --- | --- |
| `choice` | pick one option | `criteria` maps option name → description |
| `noul` | yes/no | `criteria` empty |
| `score` | ordered levels | `criteria` is an array, low → high |

`state` carries what the agent knows about its work in progress; `questions` are
the calls it has to make about its own task. One request can ask several
questions; each answer comes back with probabilities and a confidence.

```json
{
  "state": {
    "task":  "Add exponential backoff to the billing client",
    "diff":  "src/billing/client.ts: retry loop, 3 files touched",
    "tests": "billing unit tests green; one unrelated e2e flaked"
  },
  "questions": {
    "next": {"type": "choice", "instructions": "What should the agent do next?",
             "criteria": {"commit": "work is complete and tested",
                          "test": "run the flaky suite again first",
                          "ask": "scope or design is unclear"}},
    "done": {"type": "noul",   "instructions": "Is the task complete?"},
    "risk": {"type": "score",  "instructions": "How risky is this change to ship?",
             "criteria": ["local edit", "shared code", "user-facing API"]}
  }
}
```

### 5. Send it

```sh
curl http://localhost:8080/v1/systemone -H 'Content-Type: application/json' -d @request.json
```

The response maps each question key to its answer: `choice` names the option,
`noul` gives one probability, `score` gives a level plus the probability curve.

### 6. Act on the answer

- `choice`: take the named option.
- `noul`: llama-server applies no floor. To match the model's serving, floor at
  0.801: if `max(p, 1 - p) < 0.801`, snap `p` to 0.801 (p ≥ 0.5) or 0.199.
- `score`: use the returned level; it orders the criteria array.

Read `confidence` before trusting a single answer: a low confidence on a
`choice` question means the runner-up is close.

## Notes

- Images ride in a top-level `images` array of data URLs.
- The model is `h2oai/h2o-lightning-4b-gguf:Q4_K_M` (2.71 GB), the repo default
  tag and within noise of its BF16 answers; see `preset.ini` for the rest of the
  flags and why each is set.