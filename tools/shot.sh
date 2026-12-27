#!/bin/bash
# A picture of a scene, taken in the background: no window, no sound, the keyboard stays where it is.
#   tools/shot.sh /abs/out.png res://game/empty_place.tscn [--frames=30] [--size=1280x720] [--from=x,y,z --at=x,y,z]
# A scene with no camera of its own (a kit piece) is framed and lit automatically; --from/--at place the camera.
# A scene with its own camera, or a UI screen, is shown as it is.
{ # (read whole before it runs: an edit to this file while a run is under way can't break that run)
cd "$(dirname "$0")/.." || exit 2
. tools/lib.sh
OUT="$1"; SCENE="$2"; shift 2
SIZE=1280x720
for a in "$@"; do case "$a" in --size=*) SIZE=${a#--size=};; esac; done
rm -f "$OUT"; LOG=$(mktemp)
tools/godot.sh --path godot --audio-driver Dummy --resolution "$SIZE" res://tests/shot.tscn -- --scene="$SCENE" --out="$OUT" "$@" >"$LOG" 2>&1
grep -E "SCRIPT ERROR|^ERROR" -A2 "$LOG" | without_noise | head -20
rm -f "$LOG"
[ -f "$OUT" ] && echo "saved $OUT" || { echo "no picture"; exit 1; }
exit
}
