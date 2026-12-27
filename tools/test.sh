#!/bin/bash
# Runs the tests: tools/test.sh [--only=part,part] [--list]. --only matches file paths, so a folder name runs
# that feature's tests. Prints failures and a total; exit code 1 on a failure or a script error (a test that
# crashes stops quietly, so it would otherwise count as passed).
cd "$(dirname "$0")/.." || exit 2
. tools/lib.sh
LOG=$(mktemp); trap 'rm -f "$LOG"' EXIT
tools/godot.sh --headless --path godot res://tests/run.tscn --fixed-fps 120 -- "$@" >"$LOG" 2>&1; CODE=$?
without_noise <"$LOG"
if grep -q "SCRIPT ERROR" "$LOG"; then echo "FAILED: $(grep -c 'SCRIPT ERROR' "$LOG") script error(s) above"; exit 1; fi
exit $CODE
