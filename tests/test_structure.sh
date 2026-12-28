#!/bin/sh

# Test: every folder directly under skills/ is an agent skill —
# it must contain a SKILL.md with name and description frontmatter.
# Run from the repo root: sh tests/test_structure.sh

set -e

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
FAIL=0

check() {
    if [ ! -f "$1" ]; then
        echo "FAIL: $1"
        FAIL=1
    fi
}

check_frontmatter() {
    skill_md="$1"
    # First line must open a YAML frontmatter fence.
    first=$(sed -n '1p' "$skill_md")
    if [ "$first" != "---" ]; then
        echo "FAIL: $skill_md has no frontmatter fence on line 1"
        FAIL=1
        return
    fi
    # Somewhere before the closing fence, name: and description: must appear.
    body=$(sed -n '2,/^---$/p' "$skill_md")
    for key in name: description:; do
        if ! printf '%s\n' "$body" | grep -q "^$key"; then
            echo "FAIL: $skill_md frontmatter is missing $key"
            FAIL=1
        fi
    done
}

for dir in "$ROOT"/skills/*/; do
    [ -d "$dir" ] || continue
    check "$dir/SKILL.md"
    check_frontmatter "$dir/SKILL.md"
done

# The basswood skill needs its preset.
check "$ROOT/skills/basswood/preset.ini"

# The skill's helper scripts must exist and be executable.
for script in ensure_llama.sh eval_context.sh; do
    check "$ROOT/scripts/$script"
    if [ -f "$ROOT/scripts/$script" ] && [ ! -x "$ROOT/scripts/$script" ]; then
        echo "FAIL: scripts/$script is not executable"
        FAIL=1
    fi
done

if [ "$FAIL" -eq 0 ]; then
    echo "PASS: skills structure is valid"
else
    echo "FAIL: skills structure has problems (see above)"
fi

exit "$FAIL"