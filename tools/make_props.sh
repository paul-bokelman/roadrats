#!/bin/bash
# The small things, from art/props/out into the game: godot/things/models/*.glb.   tools/make_props.sh
# (made in Blender by art/props/build.py; their shapes are in godot/things/pieces: if a size changed, keep them in step)
cd "$(dirname "$0")/.." || exit 2
TO=godot/things/models
USED="hay_bale crate egg_crate egg cooler gas_can water_jug beer_bottle beer_broken_neck spare_wheel rope_coil plank shovel
rock_small rock_big lantern egg_broken beer_bottle_empty beer_broken_base beer_shard_1 beer_shard_2 beer_shard_3 traffic_cone cattle_skull cash_roll jar_fun_pills jar_broken pill_1 pill_2 pill_3 pill_4 pill_5 pill_6 pill_7 pill_8
bean_can sandwich melon melon_splat plank_half boot hubcap flamingo trophy radio"
mkdir -p $TO
for f in $USED; do cp "art/props/out/$f.glb" $TO/ || exit 1; done
tools/check.sh --import
# (a new model comes without its import script, which puts the look's materials on it)
for f in $TO/*.glb.import; do
	grep -q 'import_script/path=""' "$f" && sed -i '' 's#import_script/path=""#import_script/path="res://look/dress.gd"#' "$f" && AGAIN=1
done
[ -z "$AGAIN" ] || tools/check.sh --import
