#!/bin/bash
# One-command check: import + all tests + smoke run. Usage: bash tools/check.sh
# Exit 0 only if everything is clean. Logs: reports/check_*.log (not in git).
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot}"; command -v "$GODOT" >/dev/null || GODOT="$HOME/godot/godot"
mkdir -p reports; fail=0
"$GODOT" --headless --path . --import > reports/check_import.log 2>&1
n=$(grep -cE "ERROR|WARNING" reports/check_import.log)
if [ "$n" -eq 0 ]; then echo "IMPORT ok"; else echo "IMPORT FAIL ($n ERROR/WARNING lines, see reports/check_import.log)"; fail=1; fi
"$GODOT" --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a res://tests --ignoreHeadlessMode -c > reports/check_tests.log 2>&1; code=$?
summary=$(sed 's/\x1b\[[0-9;]*m//g' reports/check_tests.log | grep "Overall Summary" | tail -1 | sed 's/Overall Summary: *//')
if [ "$code" -eq 0 ]; then echo "TESTS ok: $summary"; else echo "TESTS FAIL (exit $code): $summary — see reports/check_tests.log"; fail=1; fi
"$GODOT" --headless --path . --quit-after 120 > reports/check_smoke.log 2>&1
n=$(grep -cE "ERROR|WARNING" reports/check_smoke.log)
if [ "$n" -eq 0 ]; then echo "SMOKE ok (120 frames)"; else echo "SMOKE FAIL ($n ERROR/WARNING lines, see reports/check_smoke.log)"; fail=1; fi
[ "$fail" -eq 0 ] && echo "ALL OK" || echo "SOMETHING FAILED"
exit $fail
