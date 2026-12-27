extends Node
## The main scene: starts the game and does what the command line asks (net/net_launch.gd).


func _ready() -> void:
	if Settings.restarting:
		return
	App.begin()
	if not Net.start_from_launch():
		App.to_menu()             # menu: the start menu
