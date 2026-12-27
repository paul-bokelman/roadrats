#!/bin/bash
# Runs the tests: tools/test.sh [--only=part,part] [--list]. --only matches file paths, so a folder name runs
# that feature's tests. Prints failures and a total; exit code 1 on a failure or a script error (a test that
# crashes stops quietly, so it would otherwise count as passed).
{ # (read whole before it runs: an edit to this file while a run is under way can't break that run)
cd "$(dirname "$0")/.." || exit 2
. tools/lib.sh
LOG=$(mktemp); trap 'rm -f "$LOG"' EXIT
for attempt in 1 2; do
	tools/godot.sh --headless --path godot res://tests/run.tscn --fixed-fps 120 -- "$@" >"$LOG" 2>&1; CODE=$?
	if [ $attempt = 1 ] && did_not_compile "$LOG"; then say_it_did_not_compile "$LOG"; sleep 45; continue; fi
	break
done
without_noise <"$LOG"
if grep -q "SCRIPT ERROR" "$LOG"; then echo "FAILED: $(grep -c 'SCRIPT ERROR' "$LOG") script error(s) above"; exit 1; fi
exit $CODE
exit
}
