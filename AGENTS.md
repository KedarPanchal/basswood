# AGENTS.md

This repo is a collection of agent skills, each a folder under `skills/` that a
coding-agent harness can discover and invoke (e.g. `/basswood`). The first skill,
`basswood`, routes decisions to a local H2O Lightning 4B model served by llama-server.

## Structure

```
skills/
  basswood/
    SKILL.md      The skill itself: frontmatter (name, description) + workflow.
    preset.ini    llama-server model preset (--models-preset), one section per model.
scripts/
  ensure_llama.sh    Installs llama.cpp if llama-server is not on PATH.
  eval_context.sh    Prints the context size this machine should serve at (tiered off free memory).
  lint-skills-structure.sh   Lints every skills/* folder for SKILL.md + frontmatter.
tests/
  test_structure.sh  Structure assertions; the executable bit check lives here too.
```

Skills are markdown documents, not code modules: everything a skill needs lives
in its folder (`SKILL.md` plus supporting files like `preset.ini`). Helper
scripts live in `scripts/` and are referenced by relative path from the repo
root (`scripts/eval_context.sh`).

## Contributes here

- **POSIX `sh` only.** No bashisms (`[[`, arrays, `local`, process substitution).
  Every script runs under `set -e` and takes no arguments unless documented.
- **SKILL.md shape.** Line 1 must be a `---` fence; frontmatter needs `name:`
  and `description:` (the description names the triggers so the harness can
  reach the skill without a slash command). Body: numbered workflow steps,
  exact commands, and how to act on outputs.
- **preset.ini is llama-server's real format.** Keys are CLI flags minus leading
  dashes (`c`, `np`, `no-kv-unified`, …); sections are `[*]` (global) plus one
  per model. Precedence: CLI > model section > `[*]`. Comment the *why* of each
  non-obvious flag; the header comment says how to load it.
- **Derive, don't hardcode.** Machine-dependent values (like context size) come
  from `eval_context.sh` at launch time and go on the command line, not into
  `preset.ini`.
- **Keep tests honest.** `tests/test_structure.sh` and
  `scripts/lint-skills-structure.sh` assert the same invariants (every
  `skills/*` folder has a frontmatter'd `SKILL.md`); new skills must pass both,
  and new scripts must be executable.
- **Model facts.** The basswood decisions ride `/v1/systemone` (the only decision
  endpoint); question types are `choice` / `noul` / `score`; the GGUFs need
  llama.cpp build 11773+; `Q4_K_M` is the laptop-sized default tag.
- **Commits.** Append `Co-Authored-By: opencode <noreply@opencode.ai>` after a
  blank line at the end of every commit message.

## Verification

From the repo root:

```sh
scripts/lint-skills-structure.sh && tests/test_structure.sh
scripts/ensure_llama.sh          # exit 0 = llama-server on PATH
scripts/eval_context.sh          # echoes a token count
```

Nothing here requires starting llama-server; the skill deliberately avoids a
second server instance because VRAM is shared with the harness's own model.