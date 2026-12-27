#!/bin/bash
# Runs Godot with the arguments given, in the background: it never shows a window, never takes the keyboard
# focus and never appears in the Dock (it still renders, so pictures and performance runs work).
# Never more than 4 run at once on this Mac (it crashed at 8-10): a fifth waits its turn. The slots (and the quiet copy
# of Godot) are shared with the other game on this Mac, in ~/.cache/ratz: keep that path.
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
			trap 'exit 130' INT TERM
			# (the library has to be named on this very line: macOS drops it when it passes through a shell)
			DYLD_INSERT_LIBRARIES="$Q/quiet.dylib" "$Q/GodotQuiet.app/Contents/MacOS/Godot" "$@"
			exit $?
		fi
		holder=$(cat "$DIR/$i/pid" 2>/dev/null)
		if [ -n "$holder" ] && ! kill -0 "$holder" 2>/dev/null; then rm -rf "$DIR/$i"; fi
	done
	sleep 1
done
