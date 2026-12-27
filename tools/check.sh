#!/bin/bash
# Looks for script errors: tools/check.sh [--import] [res://scene.tscn ...]   (no scene: the main scene)
# --import first after adding a class_name, a model or any other asset. Prints the errors; exit code 1 if any.
{ # (read whole before it runs: an edit to this file while a run is under way can't break that run)
cd "$(dirname "$0")/.." || exit 2
. tools/lib.sh
OUT=$(mktemp)
list_steam_plugin
if [ "$1" = "--import" ]; then shift; tools/godot.sh --headless --path godot --import >"$OUT" 2>&1; fi
[ $# -eq 0 ] && set -- ""
for scene in "$@"; do tools/godot.sh --headless --path godot $scene --quit-after 60 >>"$OUT" 2>&1; done
grep -E "SCRIPT ERROR|^ERROR|Parse Error|^   at: " "$OUT" | without_noise
STATUS=$?
rm -f "$OUT"
[ $STATUS -ne 0 ]
exit
}
