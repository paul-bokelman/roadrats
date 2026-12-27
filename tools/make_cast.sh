#!/bin/bash
# The guy and his clothes, from their shapes to the game: art/characters/cast -> godot/cast/guy.glb.   tools/make_cast.sh
cd "$(dirname "$0")/.." || exit 2
blender -b --factory-startup -P art/characters/cast/build.py 2>&1 | grep -E "^BUILT|Error|error|File"
tools/check.sh --import
# (a new model comes without its import script, which puts the look's materials on it)
if grep -q 'import_script/path=""' godot/cast/guy.glb.import; then
	sed -i '' 's#import_script/path=""#import_script/path="res://look/dress.gd"#' godot/cast/guy.glb.import
	tools/check.sh --import
fi
