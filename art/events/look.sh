#!/bin/sh
# ./look.sh look_cow.py views rust : builds, renders small and puts the pictures on one sheet (renders/sheet.jpg)
cd "$(dirname "$0")"; S=$1; shift; rm -f renders/q_*.jpg
blender -b --factory-startup -P "$S" -- "$@" 2>&1 | grep -E "TRIS|UNWRAP|shared|Error|line |rror|SIZE"
cd renders && ffmpeg -v error -y -pattern_type glob -i 'q_*.jpg' -vf "tile=${TILE:-2x3}" -frames:v 1 sheet.jpg
