#!/bin/sh
# ./look2.sh sheet-layout script.py args : like look.sh, for scripts that take one set of arguments a run (split them with +)
cd "$(dirname "$0")"; T=$1; S=$2; shift 2; rm -f renders/q_*.jpg
for a in "$@"; do blender -b --factory-startup -P "$S" -- $(echo "$a" | tr + ' ') 2>&1 | grep -E "TRIS|SIZE|OUT|Error|line [0-9]|rror"; done
cd renders && ffmpeg -v error -y -pattern_type glob -i 'q_*.jpg' -vf "tile=$T" -frames:v 1 sheet.jpg
