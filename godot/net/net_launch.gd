class_name NetLaunch
extends RefCounted
## What the game was started to do, from its command line (after `--`):
##   --host[=port]   --join=<address[:port] | steam>   --steam   --name=<name>
## Steam itself adds `+connect_lobby <id>` when a friend's invite started the game.

var hosts := false
var port := 0                ## 0: the usual one
var target := ""             ## what to join; empty: nothing
var steam := false
var name := ""


static func read(user_args: PackedStringArray, engine_args: PackedStringArray) -> NetLaunch:
	var launch := NetLaunch.new()
	for arg: String in user_args:
		var value := arg.get_slice("=", 1) if "=" in arg else ""
		match arg.get_slice("=", 0):
			"--host":
				launch.hosts = true
				launch.port = value.to_int()
			"--join":
				launch.target = value
			"--steam":
				launch.steam = true
			"--name":
				launch.name = value
	var all := engine_args + user_args
	var invite := all.find("+connect_lobby")
	if invite >= 0 and invite + 1 < all.size() and all[invite + 1].is_valid_int():
		launch.target = "steam:" + all[invite + 1]
	launch.steam = launch.steam or launch.target.begins_with("steam")
	return launch
