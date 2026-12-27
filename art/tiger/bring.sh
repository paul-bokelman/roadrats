#!/bin/bash
# The tiger, its cage and the straps into the game: art/tiger/out -> godot/tiger/models.   art/tiger/bring.sh
cd "$(dirname "$0")/../.." || exit 2
TO=godot/tiger/models
for name in tiger cage strap; do
	[ -f "art/tiger/out/$name.glb" ] && ! cmp -s "art/tiger/out/$name.glb" "$TO/$name.glb" && cp "art/tiger/out/$name.glb" "$TO/$name.glb" && echo "brought $name"
done
tools/check.sh --import
# (a new model comes without its import script, which puts the look's materials on it)
if grep -q 'import_script/path=""' $TO/*.import; then
	sed -i '' 's#import_script/path=""#import_script/path="res://look/dress.gd"#' $TO/*.glb.import
	tools/check.sh --import
fi
