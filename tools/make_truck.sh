#!/bin/bash
# The truck and its trailer, from art/truck/out into the game: godot/truck/look/*.glb.   tools/make_truck.sh
# (made in Blender by art/truck/export.py; if a size changed, keep the shapes in truck.tscn and trailer.tscn in step)
cd "$(dirname "$0")/.." || exit 2
cp art/truck/out/truck.glb art/truck/out/trailer.glb godot/truck/look/ || exit 1
tools/check.sh --import
# (a new model comes without its import script, which puts the look's materials on it)
# (nor with the names left alone: "steering_wheel" would become a VehicleWheel3D)
for f in godot/truck/look/truck.glb.import godot/truck/look/trailer.glb.import; do
	grep -q 'import_script/path=""' "$f" && sed -i '' 's#import_script/path=""#import_script/path="res://look/dress.gd"#' "$f" && AGAIN=1
	grep -q "use_node_type_suffixes=true" "$f" && sed -i '' "s#use_node_type_suffixes=true#use_node_type_suffixes=false#" "$f" && AGAIN=1
done
[ -z "$AGAIN" ] || tools/check.sh --import
