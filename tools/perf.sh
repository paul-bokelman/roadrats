#!/bin/bash
# Measures the game at its heaviest against the budget (docs/ARCHITECTURE.md, Performance): a stop, then the stampede,
# with four on the rig, the tiger out, twenty loose things and the radio on. About two minutes, in the background.
#   tools/perf.sh [seed] [--basic] [--pictures=/abs/dir]
#   --basic   what a weak PC starts with: the Basic renderer (Godot's Mobile) and Low. As it comes: Forward+ and Medium
#   --pictures: saves what is measured, to look at (the numbers are worth nothing then)
# The numbers are this Mac's, at this moment: run nothing else heavy meanwhile (tools/heartbeat.sh 0 shows the load).
cd "$(dirname "$0")/.." || exit 2
. tools/lib.sh
SEED=1; ENGINE=(--rendering-method forward_plus); ARGS=()
for a in "$@"; do case "$a" in
	--basic) ENGINE=(--rendering-method mobile); ARGS+=("$a");;
	--pictures=*) mkdir -p "${a#--pictures=}"; ARGS+=("$a");;
	[0-9]*) SEED=$a;;
	*) sed -n 2,8p "$0"; exit 2;;
esac; done
load() { sysctl -n vm.loadavg | awk '{print $2}'; }
others() { ls "$HOME/.cache/ratz/godot_slots" 2>/dev/null | wc -l | tr -d ' '; }
echo "before: load $(load) on $(sysctl -n hw.ncpu) cores, $(others) other Godot running"
tools/godot.sh --path godot --audio-driver Dummy "${ENGINE[@]}" --resolution 1920x1080 res://tests/perf_run.tscn -- "$SEED" "${ARGS[@]}" 2>&1 \
	| without_noise | grep -vE "^Vulkan|^Metal|^OpenGL"
echo "after: load $(load), $(others) other Godot running"
