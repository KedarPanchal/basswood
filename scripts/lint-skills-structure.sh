#!/bin/sh

# POSIX-compliant lint for the skills folder.
#
# Rules (an agent skill folder must satisfy all of them):
#   1. skills/ exists.
#   2. Every subfolder of skills/ is a skill: it contains a SKILL.md.
#   3. Every SKILL.md opens with --- frontmatter carrying name: and description:.
#   4. Skill folders contain only skill material: SKILL.md, preset.ini,
#      scripts/, references/ — no stray Python or test files at the skill root.
#
# Usage: scripts/lint-skills-structure.sh [repo-root]  (defaults to the repo root)

set -e

ROOT=${1:-$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)}
SKILLS="$ROOT/skills"

if [ ! -d "$SKILLS" ]; then
    echo "ERROR: $SKILLS does not exist"
    exit 1
fi

fail=0

for dir in "$SKILLS"/*/; do
    [ -d "$dir" ] || continue
    name=$(basename -- "$dir")

    if [ ! -f "$dir/SKILL.md" ]; then
        echo "ERROR: skills/$name has no SKILL.md"
        fail=1
        continue
    fi

    # Frontmatter fence on line 1, with name: and description: before it closes.
    if [ "$(sed -n '1p' "$dir/SKILL.md")" != "---" ]; then
        echo "ERROR: skills/$name/SKILL.md has no frontmatter fence on line 1"
        fail=1
        continue
    fi
    body=$(sed -n '2,/^---$/p' "$dir/SKILL.md")
    for key in name: description:; do
        if ! printf '%s\n' "$body" | grep -q "^$key"; then
            echo "ERROR: skills/$name/SKILL.md frontmatter is missing $key"
            fail=1
        fi
    done

    # Stray files at the skill root that are not skill material.
    for f in "$dir"*; do
        base=$(basename -- "$f")
        case "$base" in
            SKILL.md|preset.ini|scripts|references) continue ;;
        esac
        echo "WARN: skills/$name/$base is not skill material"
    done
done

if [ "$fail" -eq 0 ]; then
    echo "OK: skills structure lints clean"
else
    echo "NOT OK: see errors above"
fi

exit "$fail"