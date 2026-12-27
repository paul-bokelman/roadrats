#!/bin/sh
# sheet.sh out.jpg columns width height a b c ... : many pictures at once, for looking
out=$1; c=$2; w=$3; h=$4; shift 4; n=$#; i=0; in=""; f=""; l=""
for p in "$@"; do in="$in -i $p"; f="$f[$i]scale=$w:$h:force_original_aspect_ratio=decrease,pad=$w:$h:(ow-iw)/2:(oh-ih)/2[a$i];"; l="$l[a$i]"; i=$((i+1)); done
[ $n -eq 1 ] && exec ffmpeg -v error -y -i "$1" -vf "scale=$w:-1" "$out"
lay=$(python3 -c "print('|'.join(f'{i%$c*$w}_{i//$c*$h}' for i in range($n)))")
ffmpeg -v error -y $in -filter_complex "$f${l}xstack=inputs=$n:layout=$lay:fill=black" -q:v 3 $out
