#!/bin/sh

# Ensure llama-server is on PATH, installing it if it is not.
#
# Install order: Homebrew (macOS/Linux), then the llama.app installer
# (the model card's own one-liner for macOS/Linux).
#
# Usage: scripts/ensure_llama.sh   — exits 0 when llama-server is usable.

set -e

if command -v llama-server >/dev/null 2>&1; then
    echo "llama-server: $(command -v llama-server)"
    exit 0
fi

echo "llama-server not found; installing llama.cpp..." >&2

if command -v brew >/dev/null 2>&1; then
    brew install llama.cpp
elif command -v curl >/dev/null 2>&1; then
    curl -LsSf https://llama.app/install.sh | sh
else
    echo "ERROR: neither brew nor curl is available to install llama.cpp" >&2
    exit 1
fi

if command -v llama-server >/dev/null 2>&1; then
    echo "llama-server: $(command -v llama-server)"
    exit 0
fi

echo "ERROR: install finished but llama-server is still not on PATH" >&2
exit 1