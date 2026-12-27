#!/bin/sh
cd "$(dirname "$0")"; blender -b -P look_body.py 2>&1 | grep -E "TRIS|UNWRAP|Error|line |rror"
cd renders && ffmpeg -v error -y -i b_side.jpg -i b_34.jpg -i b_front.jpg -i b_back.jpg -filter_complex "[0][1]hstack[a];[2][3]hstack[b];[a][b]vstack" b_sheet.jpg
