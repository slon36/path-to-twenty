#!/bin/bash
# Bot measurement over several seeds with a summary table.
# Usage: bash tools/bot_runs.sh LABEL MINUTES "SEEDS" [extra bot flags...]
# Example: bash tools/bot_runs.sh fate 7 "1 2 3 4 5" --immortal --collect-all --subclass=fate
# Logs: reports/bot_LABEL_seedN.log; summary printed and saved to reports/bot_LABEL_summary.txt
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot}"; command -v "$GODOT" >/dev/null || GODOT="$HOME/godot/godot"
label="${1:?label}"; minutes="${2:?minutes}"; seeds="${3:?seeds}"; shift 3
frames=$((minutes * 3600)); mkdir -p reports
for s in $seeds; do
  "$GODOT" --headless --path . --fixed-fps 60 --quit-after "$frames" -- --bot --seed="$s" "$@" \
    > "reports/bot_${label}_seed${s}.log" 2>&1
done
python3 tools/bot_summary.py "$label" $seeds | tee "reports/bot_${label}_summary.txt"
