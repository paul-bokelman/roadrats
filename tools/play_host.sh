#!/bin/bash
# Host a game for a friend: tools/play_host.sh          (they join by address)
#                           tools/play_host.sh steam    (they join through Steam)
# Anything after that goes to the game, for example --name=Alex.
# See docs/PLAYING_TOGETHER.md.
[ "$1" = "steam" ] && { STEAM=1; shift; }
. "$(dirname "$0")/play_common.sh"
if [ -n "$STEAM" ]; then
	echo "Hosting on Steam. Your friend runs: tools/play_join.sh steam"
	exec "$GODOT" --path godot -- --host --steam "$@"
fi
TAILSCALE=$(command -v tailscale || echo /Applications/Tailscale.app/Contents/MacOS/Tailscale)
ADDRESS=$("$TAILSCALE" ip -4 2>/dev/null | head -1)
if [ -n "$ADDRESS" ]; then echo "Hosting. Your friend runs: tools/play_join.sh $ADDRESS"
else echo "Hosting. Tailscale isn't running, so only people on your own network can join: tools/play_join.sh $(ipconfig getifaddr en0 2>/dev/null || hostname)"; fi
exec "$GODOT" --path godot -- --host "$@"
