#!/bin/bash
# The six guys, from their shapes to the game: art/characters/cast -> godot/cast/models.   tools/make_cast.sh [ABCDEF]
cd "$(dirname "$0")/.." || exit 2
blender -b --factory-startup -P art/characters/cast/build.py -- "$@" 2>&1 | grep -E "^BUILT|Error|error|File"
tools/check.sh --import
# (a new model comes without its import script, which puts the look's materials on it)
if grep -l 'import_script/path=""' godot/cast/models/*.import >/dev/null 2>&1; then
	sed -i '' 's#import_script/path=""#import_script/path="res://look/dress.gd"#' godot/cast/models/*.import
	tools/check.sh --import
fi
