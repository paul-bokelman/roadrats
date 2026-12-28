#!/bin/bash
# Runs Godot with the arguments given, in the background: it never shows a window, never takes the keyboard
# focus and never appears in the Dock (it still renders, so pictures and performance runs work).
# Never more than 11 run at once on this Mac (raised from 9 on the evening of 2026-12-27 for fifteen agents; memory stayed two thirds free), and of those never more than 4 that draw pictures (films, shots: anything
# without --headless): the rest wait their turn. It crashed at 8-10 when the limit was unknown; 4 was the first limit,
# raised to 7 and then 9 on 2026-12-27 when runs queued while the Mac sat idle (32 GB, 10 cores; a headless run takes about 300 MB). The slots (and the quiet copy
# of Godot) are shared with the other game on this Mac, in ~/.cache/ratz: keep that path.
# A run that hangs (no processor time for RR_GODOT_STALL seconds, 70 by default) is stopped and exits with 124.
# Everything that starts Godot for a check, a test, a picture or a measurement goes through here.
# A person who wants to see and play the game starts `godot` directly instead.
{ # (read whole before it runs: an edit to this file while a run is under way can't break that run)
SLOTS=${RATZ_GODOT_SLOTS:-11}
DRAWING=${RATZ_GODOT_DRAWING:-4}
DIR="$HOME/.cache/ratz/godot_slots"
Q="$HOME/.cache/ratz/quiet"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$DIR"
if [ ! -x "$Q/GodotQuiet.app/Contents/MacOS/Godot" ] || [ ! -f "$Q/quiet.dylib" ] || [ /Applications/Godot.app -nt "$Q/GodotQuiet.app" ]; then
	# A private copy of Godot that cannot activate (made again when Godot is upgraded). The installed app is not changed.
	if mkdir "$Q.lock" 2>/dev/null; then
		mkdir -p "$Q"; rm -rf "$Q/GodotQuiet.app"; cp -cR /Applications/Godot.app "$Q/GodotQuiet.app"
		clang -dynamiclib -fobjc-arc -framework AppKit "$HERE/quiet/quiet.m" -o "$Q/quiet.dylib"
		plutil -replace CFBundleIdentifier -string local.ratz.godotquiet "$Q/GodotQuiet.app/Contents/Info.plist"
		plutil -replace LSBackgroundOnly -bool true "$Q/GodotQuiet.app/Contents/Info.plist"
		codesign --force --deep -s - "$Q/GodotQuiet.app" 2>/dev/null
		rmdir "$Q.lock"
	else
		while [ -d "$Q.lock" ]; do sleep 1; done
	fi
fi
SLOT=""; TOKEN=""; child=""
trap '[ -n "$child" ] && kill "$child" 2>/dev/null; [ -n "$SLOT" ] && rm -rf "$SLOT"; [ -n "$TOKEN" ] && rm -rf "$TOKEN"' EXIT
trap 'exit 130' INT TERM
# Takes the first free place among `count` in `dir` (a folder holding the owner's pid); waits until there is one.
take() {  # dir count -> prints the place
	local dir=$1 count=$2 i holder
	mkdir -p "$dir"
	while :; do
		for i in $(seq 1 "$count"); do
			if mkdir "$dir/$i" 2>/dev/null; then echo $$ > "$dir/$i/pid"; echo "$dir/$i"; return; fi
			holder=$(cat "$dir/$i/pid" 2>/dev/null)
			if [ -n "$holder" ] && ! kill -0 "$holder" 2>/dev/null; then rm -rf "$dir/$i"; fi
		done
		sleep 1
	done
}
asked=$(date +%s)
case " $* " in *" --headless "*) ;; *) TOKEN=$(take "$HOME/.cache/ratz/godot_drawing" "$DRAWING") ;; esac
SLOT=$(take "$DIR" "$SLOTS")
began=$(date +%s)
# (the library has to be named on this very line: macOS drops it when it passes through a shell)
DYLD_INSERT_LIBRARIES="$Q/quiet.dylib" "$Q/GodotQuiet.app/Contents/MacOS/Godot" "$@" <&0 &
child=$!
# A run that has stopped working (no processor time used for STALL seconds) is ended, so it can't hold a slot
# for ever: two such runs held half the slots for a quarter of an hour (2026-12-27). It exits with 124.
# (A hung run still ticks a hundredth of a second now and then: on 2026-12-27 nine of them held every slot for ten
# minutes because the count began again at each tick. So it is "less than half a second of work in the whole time".)
used() { ps -o time= -p "$1" 2>/dev/null | awk -F'[:.]' '{ n = NF; s = $(n-1) + $n / 100; if (n >= 3) s += $(n-2) * 60; if (n >= 4) s += $(n-3) * 3600; printf "%d", s * 100 }'; }
( last=$(used "$child"); still=0
  while kill -0 "$child" 2>/dev/null; do
	sleep 10; now=$(used "$child"); [ -z "$now" ] && break
	if [ $(( now - ${last:-0} )) -lt 20 ]; then still=$((still + 10)); else still=0; fi; last=$now
	if [ "$still" -ge "${RR_GODOT_STALL:-70}" ]; then
		echo "tools/godot.sh: this run used no processor time for ${still}s: it hung and was stopped ($*)" >&2
		kill "$child" 2>/dev/null; sleep 2; kill -9 "$child" 2>/dev/null; exit
	fi
  done ) &
watch=$!
wait "$child"; code=$?
child=""
kill "$watch" 2>/dev/null
[ "$code" -eq 143 ] && code=124
# One line per run, for tools/heartbeat.sh: when it ended, seconds waited, seconds run, exit code, what it was.
# (So that runs repeated without need, or far wider than what was changed, can be seen.)
what=$(echo "$*" | sed -E 's#/var/folders/[^ ]*##g; s#--write-movie [^ ]*#(film)#; s#/private/tmp/[^ ]*##g; s#--seen= *##' | cut -c1-160)
echo "$(date +%s) $(( began - asked )) $(( $(date +%s) - began )) $code $(basename "$PWD") $what" >> "$HOME/.cache/ratz/godot_runs.log" 2>/dev/null
exit $code
exit
}
