#!/bin/bash
# Real copies of the game on this computer play together over ENet: tools/net_smoke.sh [clients, 1 to 3]
#   tools/net_smoke.sh truck [delay ms, one way] [jitter ms] [loss %]: two copies ride and drive the truck over a bad line
#   (100 20 5 if not given), measured. IDLE=300: how many seconds the client stands still on the trailer (10 if not given). KEEP=/abs/folder keeps what they saw, for truck/track/track_film.tscn (--view=friend --seen=/abs/folder).
#   tools/net_smoke.sh game [delay] [jitter] [loss]: two copies play a short run, from the start to the buyer, over the same bad line. FRIENDS=2 or 3: one more grabs the wheel, another is left behind.
#   tools/net_smoke.sh edges [delay] [jitter] [loss]: three copies; the host opens his game from the pause menu in the middle of a drive, friends leave (at the wheel, with the meat, knocked out, as a ghost) and come back, all die, and both failed endings.
#   tools/net_smoke.sh player [delay] [jitter] [loss]: two copies see each other as ghosts, small, floating, put elsewhere and dressed, over the same bad line.
#   tools/net_smoke.sh things [delay] [jitter] [loss]: two copies pick up, hand over, throw, knock out, drag and lift, over the same bad line.
#   tools/net_smoke.sh radio [delay] [jitter] [loss]: two copies hear the same bar on the truck's radio, and both turn it, over the same bad line.
#   tools/net_smoke.sh effects [delay] [jitter] [loss]: two copies see each other drunk and on every pill, over the same bad line.
#   tools/net_smoke.sh events [delay] [jitter] [loss]: two copies live through the herd, the dust devil and the bridge's planks, over the same bad line.
#   tools/net_smoke.sh sound [delay] [jitter] [loss]: two copies talk near and far; the music and the beds make way, over the same bad line.
#   tools/net_smoke.sh menu [delay] [jitter] [loss]: two copies sit in the start menu, dress, play and end up in one photo, over the same bad line.
#   tools/net_smoke.sh keepers [delay] [jitter] [loss]: two copies rob a keeper, one before the other joins, and are chased; the buyer looks at the cargo, over the same bad line.
#   tools/net_smoke.sh stops [delay] [jitter] [loss]: the host's gas pump goes up before the client comes, who finds it burnt out; both see the buyer's plane leave, over the same bad line.
#   tools/net_smoke.sh cargo [delay] [jitter] [loss]: two copies and the statue: ropes work loose and are undone and tied, it falls off, a piece snaps, it is heaved back; the client drives while the ropes work off and it falls; he comes late, leaves and comes back, and sees it all as the host has it, over the same bad line.
#   tools/net_smoke.sh crowd: four copies, over a good line: each holds and throws his own thing, two lift one, all lies the same.
# With 2 clients it also checks what clients send each other, with 3 being kicked. Prints ALL PASSED, or what failed; exit code 1 then.
{ # (read whole before it runs: an edit to this file while a run is under way can't break that run)
cd "$(dirname "$0")/.." || exit 2
. tools/lib.sh
# Code that did not compile is usually somebody's edit in flight (see lib.sh): the whole run is made once more.
if [ -z "$RR_SMOKE_AGAIN" ]; then
	export RR_SMOKE_AGAIN=1; LOG=$(mktemp)
	tools/net_smoke.sh "$@" >"$LOG" 2>&1; CODE=$?
	if [ $CODE -ne 0 ] && did_not_compile "$LOG"; then say_it_did_not_compile "$LOG"; sleep 45; tools/net_smoke.sh "$@" >"$LOG" 2>&1; CODE=$?; fi
	cat "$LOG"; rm -f "$LOG"; exit $CODE
fi
SCENE=res://net/smoke/net_smoke.tscn; CLIENTS=${1:-1}
PORT=$((25000 + RANDOM % 5000)); CLIENT_PORT=$PORT
OUT=$(mktemp -d); LINE=
if [ "$1" = truck ] || [ "$1" = edges ] || [ "$1" = game ] || [ "$1" = things ] || [ "$1" = player ] || [ "$1" = radio ] || [ "$1" = events ] || [ "$1" = effects ] || [ "$1" = sound ] || [ "$1" = menu ] || [ "$1" = keepers ] || [ "$1" = stops ] || [ "$1" = cargo ]; then
	SCENE=res://truck/smoke/truck_smoke.tscn; [ "$1" = game ] && SCENE=res://game/trip/smoke/trip_smoke.tscn; [ "$1" = edges ] && SCENE=res://game/trip/smoke/edges_smoke.tscn; [ "$1" = things ] && SCENE=res://things/smoke/things_smoke.tscn; [ "$1" = player ] && SCENE=res://characters/smoke/player_smoke.tscn; [ "$1" = radio ] && SCENE=res://radio/smoke/radio_smoke.tscn; [ "$1" = events ] && SCENE=res://events/smoke/events_smoke.tscn; [ "$1" = effects ] && SCENE=res://effects/smoke/effects_smoke.tscn; [ "$1" = sound ] && SCENE=res://audio/smoke/sound_smoke.tscn; [ "$1" = menu ] && SCENE=res://menu/smoke/menu_smoke.tscn; [ "$1" = keepers ] && SCENE=res://keepers/smoke/keepers_smoke.tscn; [ "$1" = stops ] && SCENE=res://stops/smoke/stops_smoke.tscn; [ "$1" = cargo ] && SCENE=res://cargo/smoke/cargo_smoke.tscn
	CLIENTS=1; [ "$1" = game ] && CLIENTS=${FRIENDS:-1}; [ "$1" = edges ] && CLIENTS=2; CLIENT_PORT=$((PORT + 5000)); mkdir "$OUT.seen"
	python3 tools/bad_line.py $CLIENT_PORT $PORT "${2:-100}" "${3:-20}" "${4:-5}" & LINE=$!; disown
fi
if [ "$1" = crowd ]; then SCENE=res://things/smoke/crowd_smoke.tscn; CLIENTS=3; mkdir "$OUT.seen"; fi
# Each run needs a slot for every copy, and a host that holds one while its client waits for another can lock up
# with other runs doing the same: so only a few runs like this at once (4: eight of the nine slots at most).
TOKENS="$HOME/.cache/ratz/godot_smokes"; TOKEN=; mkdir -p "$TOKENS"
until [ -n "$TOKEN" ]; do
	for i in 1 2 3 4; do
		if mkdir "$TOKENS/$i" 2>/dev/null; then echo $$ > "$TOKENS/$i/pid"; TOKEN="$TOKENS/$i"; break; fi
		holder=$(cat "$TOKENS/$i/pid" 2>/dev/null)
		if [ -n "$holder" ] && ! kill -0 "$holder" 2>/dev/null; then rm -rf "$TOKENS/$i"; fi
	done
	[ -n "$TOKEN" ] || sleep 1
done
# The copies of one run are one build, whatever anybody saves or commits while they start (see NetBuild).
export RR_STARTED_TOGETHER="together-$PORT"
start() { tools/godot.sh --headless --path godot $SCENE -- --clients=$CLIENTS --seen="$OUT.seen" --idle="${IDLE:-10}" "$@"; }
# (a scene whose script doesn't load would never end)
# and a copy that was refused, or a run far over its time, would hold a slot for a quarter of an hour.
LONGEST=$(( ${IDLE:-10} + ${SMOKE_LONGEST:-420} ))
( t=0; while sleep 1; do [ -s "$OUT/client1" ] && t=$((t + 1))     # (the clock runs once every copy has its slot)
	if grep -qsE "Parse Error|not the same local changes|Different versions" "$OUT"/* || [ $t -gt $LONGEST ]; then
		[ $t -gt $LONGEST ] && echo "[smoke] FAIL took longer than ${LONGEST}s: stopped" >> "$OUT/host"
		pkill -f -- "--port=($PORT|$CLIENT_PORT)"; exit
	fi; done ) & WATCH=$!; disown
trap 'rm -rf "$TOKEN"; kill $WATCH $LINE 2>/dev/null; [ -n "$KEEP" ] && mkdir -p "$KEEP" && cp "$OUT.seen"/* "$KEEP"; rm -rf "$OUT.seen"' EXIT
start --role=host --port=$PORT >"$OUT/host" 2>&1 & JOBS_=($!)
for i in $(seq 1 "$CLIENTS"); do
	until grep -q "ok    hosting\|FAIL" "$OUT/host" || ! kill -0 "${JOBS_[0]}" 2>/dev/null; do sleep 0.2; done
	start --role=client --number="$i" --port=$CLIENT_PORT >"$OUT/client$i" 2>&1 & JOBS_+=($!)
done
STATUS=0
for job in "${JOBS_[@]}"; do wait "$job" || STATUS=1; done
for log in "$OUT"/*; do
	grep -q "\[smoke\] PASSED" "$log" || STATUS=1
	ERRORS=$(grep -E "SCRIPT ERROR|^ERROR" "$log" | without_noise)     # (music playing as it quits)
	# A leaver's last packet may come in after the news that he left. The engine drops it with these two errors. Only as many of
	# them pass as the copy itself could put down to somebody who had left within the last second (net/smoke/late_packets.gd).
	if [ "$1" = edges ]; then
		LATE=$(grep -c "^\[late\] a leaver's last packet" "$log")
		for dropped in 'ERROR: Parameter "pinfo" is null.' 'ERROR: Invalid packet received. Requested node was not found.'; do
			[ "$(grep -cxF "$dropped" <<<"$ERRORS")" -eq "$LATE" ] && ERRORS=$(grep -vxF "$dropped" <<<"$ERRORS")
		done
	fi
	[ -z "$ERRORS" ] || STATUS=1
done
if [ $STATUS -eq 0 ]; then
	grep -hE "\[measured\]|\[late\]" "$OUT"/*
	echo "ALL PASSED ($(cat "$OUT"/* | grep -c "\[smoke\] ok") checks, $((CLIENTS + 1)) copies)"; rm -rf "$OUT"
else
	for log in "$OUT"/*; do echo "--- $(basename "$log")"; grep -E "\[smoke\]|\[measured\]|\[late\]|\[lost\]|ERROR|WARNING|^ +at:" "$log" | without_noise; done
	echo "FAILED (logs in $OUT)"
fi
exit $STATUS
exit
}
