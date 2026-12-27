#!/bin/sh
cd "$(dirname "$0")"; v=${1:-A}; blender -b -P look_eyes.py -- $v $2 2>&1 | grep -E "TRIS|UNWRAP|Error|line |rror"
cd renders && ffmpeg -v error -y -start_number 1 -i e_${v}_%d.jpg -vf "tile=2x3" -frames:v 1 e_${v}_sheet.jpg
ffmpeg -v error -y -start_number 1 -i w_%d.jpg -vf "tile=2x3" -frames:v 1 w_sheet.jpg
