#!/bin/bash
# Real copies of the game on this computer play together over ENet: tools/net_smoke.sh [clients, 1 to 3]
# (a mode in which the copies play the game itself comes with the game)
# With 2 clients it also checks what clients send each other, with 3 being kicked. Prints ALL PASSED, or what failed; exit code 1 then.
cd "$(dirname "$0")/.." || exit 2
. tools/lib.sh
SCENE=res://net/smoke/net_smoke.tscn; CLIENTS=${1:-1}
PORT=$((25000 + RANDOM % 5000))
OUT=$(mktemp -d)
start() { tools/godot.sh --headless --path godot $SCENE -- --port=$PORT --clients=$CLIENTS "$@"; }
# (a scene whose script doesn't load would never end)
( while sleep 1; do if grep -qs "Parse Error" "$OUT"/*; then pkill -f -- "--port=$PORT"; exit; fi; done ) & WATCH=$!
trap 'kill $WATCH 2>/dev/null' EXIT
start --role=host >"$OUT/host" 2>&1 & JOBS_=($!)
for i in $(seq 1 "$CLIENTS"); do
	until grep -q "ok    hosting\|FAIL" "$OUT/host" || ! kill -0 "${JOBS_[0]}" 2>/dev/null; do sleep 0.2; done
	start --role=client --number="$i" >"$OUT/client$i" 2>&1 & JOBS_+=($!)
done
STATUS=0
for job in "${JOBS_[@]}"; do wait "$job" || STATUS=1; done
for log in "$OUT"/*; do
	grep -q "\[smoke\] PASSED" "$log" || STATUS=1
	if grep -E "SCRIPT ERROR|^ERROR" "$log" | without_noise | grep -q .; then STATUS=1; fi     # (music playing as it quits)
done
if [ $STATUS -eq 0 ]; then
	echo "ALL PASSED ($(cat "$OUT"/* | grep -c "\[smoke\] ok") checks, $((CLIENTS + 1)) copies)"; rm -rf "$OUT"
else
	for log in "$OUT"/*; do echo "--- $(basename "$log")"; grep -E "\[smoke\]|ERROR|WARNING|^ +at:" "$log" | without_noise; done
	echo "FAILED (logs in $OUT)"
fi
exit $STATUS
