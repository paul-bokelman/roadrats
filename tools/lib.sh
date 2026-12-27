# Shared by the scripts beside it: `. tools/lib.sh` from the project's folder. Not run by itself.

# What Godot says on its way out, and about itself: never a problem of ours.
GODOT_NOISE="leaked at exit|RID allocations|still in use at exit|at: cleanup|at: clear \(core/io/resource|PagedAllocator|^Godot Engine|^$"

# Passes on everything else.
without_noise() { grep -vE "$GODOT_NOISE"; }

# Lists the Steam plug-in before an import: Godot 4.8 crashes when an import discovers a plug-in by itself.
list_steam_plugin() {
	local plugin="res://addons/godotsteam/godotsteam.gdextension" list=godot/.godot/extension_list.cfg
	mkdir -p godot/.godot
	grep -qs "$plugin" "$list" || echo "$plugin" >> "$list"
}
