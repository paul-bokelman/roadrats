#!/bin/sh
cd "$(dirname "$0")"; blender -b -P look_pose.py 2>&1 | grep -E "TRIS|UNWRAP|Error|line |rror"
cd renders && ffmpeg -v error -y -start_number 0 -i p%d.jpg -vf "tile=2x3" -frames:v 1 p_sheet.jpg
