#!/bin/bash
# Join a friend's game: tools/play_join.sh 100.64.0.2    (the address their play_host.sh shows)
#                       tools/play_join.sh steam         (whichever Steam friend is hosting)
# See docs/PLAYING_TOGETHER.md.
[ -n "$1" ] || { echo "Who to join? tools/play_join.sh <address | steam>"; exit 1; }
. "$(dirname "$0")/play_common.sh"
exec "$GODOT" --path godot -- "--join=$@"
