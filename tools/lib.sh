# Shared by the scripts beside it: `. tools/lib.sh` from the project's folder. Not run by itself.

# What Godot says on its way out, and about itself: never a problem of ours.
# (SYS_COMMAND_AUTH: positions that overtook the end of somebody's hello; the engine drops them, and they come 60 times a second.
# Whatever is sent reliably shares one channel with the hello and can't overtake it.)
GODOT_NOISE="SYS_COMMAND_AUTH|scene_multiplayer.cpp:97|leaked at exit|RID allocations|still in use at exit|at: cleanup|at: clear \(core/io/resource|PagedAllocator|^Godot Engine|^$"

# Passes on everything else.
without_noise() { grep -vE "$GODOT_NOISE"; }

# Lists the Steam plug-in before an import: Godot 4.8 crashes when an import discovers a plug-in by itself.
list_steam_plugin() {
	local plugin="res://addons/godotsteam/godotsteam.gdextension" list=godot/.godot/extension_list.cfg
	mkdir -p godot/.godot
	grep -qs "$plugin" "$list" || echo "$plugin" >> "$list"
}

# True when a run's log shows code that did not compile. With many agents in one checkout that is usually somebody's
# edit in flight (a class used before its file was saved and imported), gone a moment later: the tools run once more.
did_not_compile() { grep -qE "Parse Error|Compile Error" "$1"; }
say_it_did_not_compile() {
	echo "[the code did not compile: $(grep -m1 -A1 -E 'Parse Error' "$1" | tr '\n' ' ' | cut -c1-220)]" >&2
	echo "[somebody's edit in flight, or your own: running once more in 45 s]" >&2
}
