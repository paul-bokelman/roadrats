#!/bin/bash
# Runs Godot with the arguments given, in the background: it never shows a window, never takes the keyboard
# focus and never appears in the Dock (it still renders, so pictures and performance runs work).
# Never more than 4 run at once on this Mac (it crashed at 8-10): a fifth waits its turn. The slots (and the quiet copy
# of Godot) are shared with the other game on this Mac, in ~/.cache/ratz: keep that path.
# A run that hangs (no processor time for RR_GODOT_STALL seconds, 180 by default) is stopped and exits with 124.
# Everything that starts Godot for a check, a test, a picture or a measurement goes through here.
# A person who wants to see and play the game starts `godot` directly instead.
SLOTS=${RATZ_GODOT_SLOTS:-4}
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
while :; do
	for i in $(seq 1 "$SLOTS"); do
		if mkdir "$DIR/$i" 2>/dev/null; then
			echo $$ > "$DIR/$i/pid"
			trap 'rm -rf "$DIR/$i"' EXIT
			trap 'kill "$child" 2>/dev/null; exit 130' INT TERM
			# (the library has to be named on this very line: macOS drops it when it passes through a shell)
			DYLD_INSERT_LIBRARIES="$Q/quiet.dylib" "$Q/GodotQuiet.app/Contents/MacOS/Godot" "$@" <&0 &
			child=$!
			# A run that has stopped working (no processor time used for STALL seconds) is ended, so it can't hold a slot
			# for ever: two such runs held half the slots for a quarter of an hour (2026-12-27). It exits with 124.
			( last=""; still=0
			  while kill -0 "$child" 2>/dev/null; do
				sleep 10; now=$(ps -o time= -p "$child" 2>/dev/null)
				if [ "$now" = "$last" ]; then still=$((still + 10)); else still=0; last=$now; fi
				if [ "$still" -ge "${RR_GODOT_STALL:-180}" ]; then
					echo "tools/godot.sh: this run used no processor time for ${still}s: it hung and was stopped ($*)" >&2
					kill "$child" 2>/dev/null; sleep 2; kill -9 "$child" 2>/dev/null; exit
				fi
			  done ) &
			watch=$!
			wait "$child"; code=$?
			kill "$watch" 2>/dev/null
			[ "$code" -eq 143 ] && code=124
			exit $code
		fi
		holder=$(cat "$DIR/$i/pid" 2>/dev/null)
		if [ -n "$holder" ] && ! kill -0 "$holder" 2>/dev/null; then rm -rf "$DIR/$i"; fi
	done
	sleep 1
done
