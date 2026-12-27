#!/bin/bash
# A short film of a scene, taken in the background: no window, the keyboard stays where it is.
#   tools/film.sh /abs/out.mp4 res://tests/film_sample.tscn [--seconds=4] [--size=1280x720] [--from=x,y,z --at=x,y,z]
# Beside it comes /abs/out.png: eight moments of the film in one picture, in order (left to right, then down), for whoever
# can't play a film. The film is 60 pictures a second of game time however long they take, with the game's sound.
# The camera and the light: as in tools/shot.sh. Other --options go to the scene.
{ # (read whole before it runs: an edit to this file while a run is under way can't break that run)
cd "$(dirname "$0")/.." || exit 2
. tools/lib.sh
[ $# -lt 2 ] && { sed -n 2,7p "$0"; exit 2; }
OUT="$1"; SCENE="$2"; shift 2
SIZE=1280x720; SECONDS_=4
for a in "$@"; do case "$a" in --size=*) SIZE=${a#--size=};; --seconds=*) SECONDS_=${a#--seconds=};; esac; done
SHEET="${OUT%.*}.png"
rm -f "$OUT" "$SHEET"; mkdir -p "$(dirname "$OUT")"
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
# A film is as large as the project's window, whatever --resolution says: for another size, the same project seen through
# links, with another window in its settings.
PROJECT=godot
if [ "$SIZE" != 1280x720 ]; then
	PROJECT="$WORK/project"; mkdir "$PROJECT"
	for f in godot/* godot/.godot; do ln -s "$PWD/$f" "$PROJECT/"; done
	rm "$PROJECT/project.godot"
	awk -v w="${SIZE%x*}" -v h="${SIZE#*x}" '{ print } $0 == "[display]" { print "\nwindow/size/window_width_override=" w "\nwindow/size/window_height_override=" h }' \
		godot/project.godot >"$PROJECT/project.godot"
fi
for attempt in 1 2; do
	tools/godot.sh --path "$PROJECT" --resolution "$SIZE" --write-movie "$WORK/film.avi" --fixed-fps 60 --disable-vsync \
		res://tests/shot.tscn -- "$@" --scene="$SCENE" --seconds="$SECONDS_" >"$WORK/log" 2>&1; CODE=$?
	if [ $attempt = 1 ] && did_not_compile "$WORK/log"; then say_it_did_not_compile "$WORK/log"; sleep 45; continue; fi
	break
done
grep -E "SCRIPT ERROR|^ERROR" -A2 "$WORK/log" | without_noise | head -20
[ $CODE -eq 0 ] && [ -s "$WORK/film.avi" ] || { echo "no film"; exit 1; }
ffmpeg -y -loglevel error -i "$WORK/film.avi" -c:v libx264 -crf 18 -pix_fmt yuv420p -vf "pad=ceil(iw/2)*2:ceil(ih/2)*2" -c:a aac -movflags +faststart "$OUT" || exit 1
EVERY=$(awk "BEGIN { n = int($SECONDS_ * 60 / 8); print (n < 1 ? 1 : n) }")
ffmpeg -y -loglevel error -i "$OUT" -vf "select=not(mod(n\\,$EVERY)),scale=640:-2,tile=2x4" -fps_mode passthrough -frames:v 1 "$SHEET" || exit 1
echo "saved $OUT ($(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT") s) and $SHEET"
exit
}
