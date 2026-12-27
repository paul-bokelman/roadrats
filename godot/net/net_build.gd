class_name NetBuild
extends RefCounted
## Which build of the game this is. Everyone in a session must run the same one: the engine compares network calls
## by checksum, so mixed builds break in confusing ways. Checked before a player is let in.

const PROTOCOL := 1                                  ## raise when builds without git (exports) stop being compatible
const STAMP := "res://net/build_stamp.txt"           ## an exported game has no git: its commit is written here
const STARTED_TOGETHER := "RR_STARTED_TOGETHER"       ## set by a test that starts several copies itself: the name they share

var protocol := PROTOCOL
var commit := "unknown"
var changes := ""      ## a fingerprint of the changes that aren't committed; empty when there are none


static func current() -> NetBuild:
	var build := NetBuild.new()
	if FileAccess.file_exists(STAMP):
		build.commit = FileAccess.get_file_as_string(STAMP).strip_edges()
	elif OS.has_feature("editor"):
		# Copies started together by a test on one computer are the same build by definition: asking git would refuse
		# the second one whenever somebody saved or committed a file between the two starts (tools/net_smoke.sh).
		var together := OS.get_environment(STARTED_TOGETHER)
		if together.is_empty():
			build._ask_git()
		else:
			build.commit = together
	return build


static func from_wire(data: Dictionary) -> NetBuild:
	var build := NetBuild.new()
	build.protocol = int(data.get("protocol", 0))
	build.commit = str(data.get("commit", "unknown")).left(40)
	build.changes = str(data.get("changes", "")).left(32)
	return build


func to_wire() -> Dictionary:
	return {"protocol": protocol, "commit": commit, "changes": changes}


func label() -> String:
	return commit.left(7) + (" with local changes" if changes else "")


func same_as(other: NetBuild) -> bool:
	return protocol == other.protocol and commit == other.commit and changes == other.changes


## Why a player on `guest` can't join a host on this build, in words for both of them. Empty when they can.
func refusal(guest: NetBuild) -> String:
	if same_as(guest):
		return ""
	if commit == guest.commit and protocol == guest.protocol:
		return "Same version (%s), but not the same local changes. Commit and share them, or undo them, on both computers." % commit.left(7)
	return "Different versions: the host has %s, the other player has %s. Get the same version on both computers." % [label(), guest.label()]


func _ask_git() -> void:
	var folder := ProjectSettings.globalize_path("res://")
	var head := _git(folder, ["rev-parse", "HEAD"])
	if head.is_empty():
		return
	commit = head[0]
	# Files Godot rewrites by itself are left out: they differ between computers and don't matter.
	var only := ["--", ".", ":!*.import", ":!*.uid"]
	var files := _git(folder, ["diff", "--name-only", "--relative", "HEAD"] + only)
	files.append_array(_git(folder, ["ls-files", "--others", "--exclude-standard"] + only))
	files.sort()
	var all := ""
	for file: String in files:
		all += file + FileAccess.get_md5(folder.path_join(file))
	changes = all.md5_text().left(8) if all else ""


static func _git(folder: String, arguments: Array) -> PackedStringArray:
	var output: Array = []
	var command := PackedStringArray(["-C", folder, "-c", "core.quotepath=off"])
	command.append_array(PackedStringArray(arguments))
	if OS.execute("git", command, output) != 0 or output.is_empty():
		return PackedStringArray()
	return str(output[0]).strip_edges().split("\n", false)
