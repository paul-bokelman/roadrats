#!/bin/bash
# The road events' models, from art/events/out into the game: godot/events/look.   tools/make_events.sh
# The bridge's plan (which part goes where) becomes a resource: godot/events/look/bridge_plan.tres.
cd "$(dirname "$0")/.." || exit 2
IN=art/events/out; TO=godot/events/look
mkdir -p $TO
for f in cow cow_far tumbleweed dust_devil debris bridge_kit vulture; do cp $IN/$f.glb $TO/ || exit 1; done
for coat in cream plum sand belt; do cp $IN/tex/cow_$coat.png $IN/tex/cow_${coat}_far.png $TO/ || exit 1; done
python3 tools/events_plan.py $IN/bridge_32m.json $TO/bridge_plan.tres || exit 1
tools/check.sh --import
# (a new model comes without its import script, which puts the look's materials on it)
for f in $TO/*.glb.import; do
	case $f in *dust_devil*|*vulture*) continue;; esac      # (they have a material of their own)
	grep -q 'import_script/path=""' "$f" && sed -i '' 's#import_script/path=""#import_script/path="res://look/dress.gd"#' "$f" && AGAIN=1
done
[ -z "$AGAIN" ] || tools/check.sh --import
