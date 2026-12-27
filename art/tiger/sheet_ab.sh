#!/bin/sh
cd "$(dirname "$0")/renders/cage_new"; ffmpeg -v error -y -pattern_type glob -i "$1_*.jpg" -vf "scale=960:600,tile=2x5" -frames:v 1 sheet_$1.jpg
