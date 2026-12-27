#!/bin/sh
# sheet.sh out.png a.png b.png ... : two columns, for looking at many renders at once
out=$1; shift; n=$#; i=0; in=""; f=""; l=""
for p in "$@"; do in="$in -i $p"; f="$f[$i]scale=960:600:force_original_aspect_ratio=decrease,pad=960:600:(ow-iw)/2:(oh-ih)/2[a$i];"; l="$l[a$i]"; i=$((i+1)); done
lay=$(python3 -c "print('|'.join(f'{i%2*960}_{i//2*600}' for i in range($n)))")
ffmpeg -v error -y $in -filter_complex "$f${l}xstack=inputs=$n:layout=$lay" $out
