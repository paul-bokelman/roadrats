class_name PauseMenu
extends UiScreen
## The pause menu. The game stops only if `stops_game` is set before it opens: for a player alone, never in co-op. It goes on
## the moment a friend comes in.

const INVITE := preload("res://ui/screens/invite_screen.tscn")
const SETTINGS := preload("res://ui/screens/settings_screen.tscn")

@export var stops_game := false


func _ready() -> void:
	super()
	var menu := %Menu as UiMenu
	if not Net.is_joinable():
		var items := menu.items.duplicate()
		items.erase(&"invite")
		menu.items = items
	menu.chosen.connect(_chosen)
	if stops_game:
		get_tree().paused = true
		Net.player_joined.connect(func(_who: NetPlayer) -> void: get_tree().paused = false)


func _exit_tree() -> void:
	super()
	if stops_game:
		get_tree().paused = false


func _chosen(id: StringName) -> void:
	match id:
		&"resume": close()
		&"invite": push(INVITE)
		&"settings": push(SETTINGS)
		&"leave": UiConfirm.ask(self, "Leave the game?", "Leave", _leave)


func _leave() -> void:
	close()
	App.to_menu()
