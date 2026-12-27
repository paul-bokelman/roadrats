#!/bin/sh
# lookab.sh A|B quick|full [shot ...]
cd "$(dirname "$0")"; mkdir -p renders/cage_new; blender -b -P look_ab.py -- "$@" 2>&1 | grep -E "TRIS|UNWRAP|COUNT|Error|line |rror"
