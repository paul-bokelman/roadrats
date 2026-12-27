#!/bin/bash
# Builds the kit's models (godot/kit/models) and the pieces made from them, from the scripts in tools/kit.
#   tools/make_kit.sh                 everything
#   tools/make_kit.sh barrel props      some pieces, or whole groups
#   tools/make_kit.sh --brush         the brush marks texture every material shares
# Then: tools/check.sh --import   and   tools/test.sh --only=kit
cd "$(dirname "$0")/.." || exit 2
SCRIPT=tools/kit/build.py
if [ "$1" = "--brush" ]; then SCRIPT=tools/kit/brush.py; shift; fi
LOG=$(mktemp); trap 'rm -f "$LOG"' EXIT
blender -b --factory-startup --python-exit-code 7 -P "$SCRIPT" -- "$@" >"$LOG" 2>&1
STATUS=$?
grep "^KIT" "$LOG"
[ $STATUS -eq 0 ] || { grep -vE "^KIT" "$LOG" | tail -20; exit 1; }
