#!/bin/sh
cd "$(dirname "$0")"; blender -b -P look_cage.py 2>&1 | grep -E "TRIS|UNWRAP|COUNT|Error|line |rror"
cd renders && ffmpeg -v error -y -start_number 0 -i c%d.jpg -vf "tile=2x3" -frames:v 1 c_sheet.jpg
