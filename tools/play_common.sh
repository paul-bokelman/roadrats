# Shared by play_host.sh and play_join.sh: says which version this is, warns when it can't match your friend's,
# imports what is new. Leaves you in the project folder.
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2
. tools/lib.sh
GODOT=${GODOT:-godot}
command -v "$GODOT" >/dev/null || { echo "Godot isn't installed (or set GODOT to where it is)."; exit 1; }
case "$("$GODOT" --version 2>/dev/null)" in 4.8.*) ;; *) echo "Careful: this game needs Godot 4.8, you have $("$GODOT" --version).";; esac

git fetch --quiet 2>/dev/null || echo "Careful: couldn't check for newer versions (no internet?)."
echo "Version: $(git log -1 --format='%h  %s') (branch $(git branch --show-current))"
BEHIND=$(git rev-list --count 'HEAD..@{upstream}' 2>/dev/null || echo 0)
AHEAD=$(git rev-list --count '@{upstream}..HEAD' 2>/dev/null || echo 0)
[ "$BEHIND" -gt 0 ] && echo "Careful: $BEHIND newer change(s) to get. Run: git pull"
[ "$AHEAD" -gt 0 ] && echo "Careful: $AHEAD change(s) your friend doesn't have. Run: git push"
CHANGED=$(git status --porcelain -- godot ':!*.import' ':!*.uid')
if [ -n "$CHANGED" ]; then
	echo "Careful: you have local changes, so a friend without the same ones can't join you:"
	echo "$CHANGED" | head -10
fi

# Import when the files changed since last time.
list_steam_plugin
NOW="$(git rev-parse HEAD) $(echo "$CHANGED" | git hash-object --stdin)"
if [ "$NOW" != "$(cat godot/.godot/played_version 2>/dev/null)" ]; then
	echo "Preparing the game (a few minutes the first time)..."
	tools/godot.sh --headless --path godot --import >/dev/null 2>&1 && echo "$NOW" > godot/.godot/played_version \
		|| echo "Careful: preparing didn't finish cleanly. If the game misbehaves, run this again."
fi
