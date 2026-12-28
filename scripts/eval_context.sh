#!/bin/sh

# Evaluate this machine and print the context size the H2O Lightning 4B
# decision model should run at, as a plain integer.
#
# The model file is Q4_K_M (~2.7 GB). Tiers key off memory that is free at
# launch time (VM on macOS, MemAvailable on Linux), minus the model's own
# footprint, so the context never starves the model or the rest of the box:
#
#   free - 2.7G >= 12G  -> 40960   (model card's measured config)
#   free - 2.7G >=  6G  -> 16384
#   free - 2.7G >=  4G  ->  8192
#   otherwise            ->  4096
#
# Usage: eval_context.sh   (echo a token count, e.g. for llama-server -c)

set -e

MODEL_BYTES=2710000000   # Q4_K_M download size, the dominant VRAM cost

# Free memory at launch, in bytes.
free_bytes=""
case "$(uname -s)" in
    Darwin)
        # vm_stat reports free pages plus purgeable ones; count both.
        pages=$(vm_stat | awk '
            /^Pages free/ {gsub(/\./, "", $3); free = $3}
            /^Pages purgeable/ {gsub(/\./, "", $3); purg = $3}
            END {print free + purg}
        ')
        free_bytes=$((pages * 16384))
        ;;
    *)
        # Linux: MemAvailable is what the kernel says is usable right now.
        avail_kb=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
        free_bytes=$((avail_kb * 1024))
        ;;
esac

if [ -z "$free_bytes" ]; then
    echo "ERROR: could not evaluate free memory" >&2
    exit 1
fi

budget=$((free_bytes - MODEL_BYTES))
[ "$budget" -lt 0 ] && budget=0

if [ "$budget" -ge $((12 * 1024 * 1024 * 1024)) ]; then
    echo 40960
elif [ "$budget" -ge $((6 * 1024 * 1024 * 1024)) ]; then
    echo 16384
elif [ "$budget" -ge $((4 * 1024 * 1024 * 1024)) ]; then
    echo 8192
else
    echo 4096
fi