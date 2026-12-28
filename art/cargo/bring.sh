#!/bin/bash
# The statue, its pieces and the rope, from art/cargo/out into the game: godot/cargo/models/*.glb.   art/cargo/bring.sh
# (made in Blender by art/cargo/statue.py; the shapes are in godot/things/pieces/statue_*.tscn: if a size changed, keep them in step)
cd "$(dirname "$0")/../.." || exit 2
TO=godot/cargo/models
mkdir -p $TO
cp art/cargo/out/*.glb $TO/ || exit 1
tools/check.sh --import
# (a new model comes without its import script, which puts the look's materials on it)
for f in $TO/*.glb.import; do
	grep -q 'import_script/path=""' "$f" && sed -i '' 's#import_script/path=""#import_script/path="res://look/dress.gd"#' "$f" && AGAIN=1
done
[ -z "$AGAIN" ] || tools/check.sh --import
