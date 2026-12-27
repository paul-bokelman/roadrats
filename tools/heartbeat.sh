#!/bin/bash
# The lead's health check of a team of agents working in this checkout: who holds the Godot slots and for how long,
# how many runs wait, how loaded the Mac is, and which folders have had commits lately (a folder with changes but no
# commit for a long time is an agent that is stuck or holding others up).
#   tools/heartbeat.sh [wait_seconds] [window_minutes]
# With wait_seconds it sleeps first, so it can be started in the background and report when it is time to look.
cd "$(dirname "$0")/.." || exit 1
[ -n "$1" ] && sleep "$1"
WIN=${2:-20}
echo "== $(date +%H:%M)  load $(sysctl -n vm.loadavg | awk '{print $2}') on $(sysctl -n hw.ncpu) cores"
echo "== Godot slots (elapsed, processor time, what)"
for d in "$HOME"/.cache/ratz/godot_slots/*/; do
	[ -d "$d" ] || continue
	holder=$(cat "$d/pid" 2>/dev/null); [ -z "$holder" ] && continue
	child=$(pgrep -P "$holder" | head -1)
	if [ -n "$child" ]; then
		ps -o etime=,time=,command= -p "$child" | sed -E 's#/Users/[^ ]*/MacOS/Godot##; s#--write-movie [^ ]*#(film)#' | cut -c1-150
	fi
done
# (each running wrapper also has a watcher of the same name: count only wrappers whose parent is not one)
wrappers=$(ps -Ao pid=,ppid=,command= | awk '$0 ~ /tools\/godot\.sh/ && $0 !~ /awk/ { pid[$1] = $2 } END { n = 0; for (p in pid) if (!(pid[p] in pid)) n++; print n }')
echo "== waiting for a slot: $(( wrappers - $(ls "$HOME"/.cache/ratz/godot_slots 2>/dev/null | wc -l) )) (of $wrappers runs asked for; 9 at once)"
echo "== drawing pictures: $(ls "$HOME"/.cache/ratz/godot_drawing 2>/dev/null | wc -l | tr -d ' ') of 3"
echo "== Blender runs: $(pgrep -f 'Blender.app' | wc -l | tr -d ' ')"
echo "== commits in the last $WIN minutes, by folder"
git log --since="$WIN minutes ago" --name-only --format= | awk -F/ 'NF{ k = ($1=="godot"||$1=="art"||$1=="docs") ? $1"/"$2 : $1; n[k]++ } END{ for (k in n) printf "%5d  %s\n", n[k], k }' | sort -k2
echo "== changed but not committed, by folder (oldest change in minutes)"
git status --porcelain | awk '{print $NF}' | while read -r f; do
	[ -e "$f" ] || continue
	age=$(( ( $(date +%s) - $(stat -f %m "$f") ) / 60 ))
	k=$(echo "$f" | awk -F/ '{ print ($1=="godot"||$1=="art"||$1=="docs") ? $1"/"$2 : $1 }')
	echo "$k $age"
done | awk '{ n[$1]++; if ($2 > o[$1]) o[$1] = $2 } END{ for (k in n) printf "%5d files, oldest %4d min  %s\n", n[k], o[k], k }' | sort -k6
echo "== last commit"
git log -1 --format="%ar: %s" | cut -c1-120
# Who has gone quiet: per owner, minutes since the last commit in its folders and since a file there was last saved.
# A long time since a commit with files still being saved = a long turn that isn't committing (others can't use it);
# long on both = waiting or stuck. Either way its queued messages are unread: interrupt and resend as one.
echo "== owners: minutes since last commit / since a file was last saved  (! = over 30 without a commit)"
now=$(date +%s)
while read -r who dirs; do
	[ -z "$who" ] && continue
	c=$(git log -1 --format=%ct -- $dirs 2>/dev/null); [ -z "$c" ] && c=0
	f=$(find $dirs -type f ! -name '*.uid' ! -name '*.import' -mmin -1440 -exec stat -f %m {} + 2>/dev/null | sort -n | tail -1); [ -z "$f" ] && f=0
	cm=$(( (now - c) / 60 )); fm=$(( (now - f) / 60 )); [ $c = 0 ] && cm=9999
	printf "%s %-8s commit %4d  saved %4d\n" "$([ $cm -gt 30 ] && echo '!' || echo ' ')" "$who" "$cm" "$fm"
done <<'OWNERS'
world godot/world godot/events
tiger godot/tiger
flow godot/game godot/rules
things godot/things godot/hands
sound godot/audio/sounds godot/audio/wiring godot/audio
effects godot/effects
music godot/radio godot/audio/music
trailer godot/truck
player godot/characters godot/keepers
cast godot/cast art/characters/cast
menu godot/menu godot/ui
OWNERS
