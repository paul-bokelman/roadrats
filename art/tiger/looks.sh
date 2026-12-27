#!/bin/sh
cd "$(dirname "$0")"; blender -b -P scene.py -- quick 2>&1 | grep -E "TRIS|UNWRAP|COUNT|Error|line |rror"
cd renders && ffmpeg -v error -y -pattern_type glob -i 't_*.jpg' -vf "tile=2x3" -frames:v 1 s_sheet.jpg
