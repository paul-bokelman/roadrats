#!/bin/sh
cd "$(dirname "$0")"; blender -b -P look_head.py -- $1 2>&1 | grep -v -E "^(Fra|Saved|$| Time|Info)" | tail -20
cd renders && ffmpeg -v error -y -i h_front.jpg -i h_34.jpg -i h_side.jpg -i h_open.jpg -filter_complex "[0][1]hstack[a];[2][3]hstack[b];[a][b]vstack" h_sheet.jpg
