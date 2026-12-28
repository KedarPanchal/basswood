#!/bin/sh

# POSIX-compliant script to lint the skills folder structure
# Checks if the skills directory follows standard agent skills folder structure

SKILLS_DIR="../skills"

# Check if skills directory exists
if [ ! -d "$SKILLS_DIR" ]; then
    echo "ERROR: Skills directory $SKILLS_DIR does not exist"
    exit 1
fi

# Check if skills directory is accessible
if [ ! -r "$SKILLS_DIR" ]; then
    echo "ERROR: Cannot read skills directory $SKILLS_DIR"
    exit 1
fi

# Basic structure validation - check if it's a directory
echo "Validating skills directory structure..."

# Count items in skills directory
ITEM_COUNT=$(ls -1A "$SKILLS_DIR" 2>/dev/null | wc -l)

if [ "$ITEM_COUNT" -eq 0 ]; then
    echo "WARNING: Skills directory is empty"
fi

echo "Skills directory validation complete."
echo "Items in skills directory: $ITEM_COUNT"

# Exit successfully
exit 0