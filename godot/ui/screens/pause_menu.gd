class_name PauseMenu
extends UiScreen
## The pause menu: the map with the road on it, the stops by name and a cross where the truck is, and the choices beside
## it. The game stops only if `stops_game` is set before it opens: for a player alone, never in co-op. It goes on
## the moment a friend comes in.

const INVITE := preload("res://ui/screens/invite_screen.tscn")
const SETTINGS := preload("res://ui/screens/settings_screen.tscn")

@export var stops_game := false


func _ready() -> void:
	super()
	var menu := %Menu as UiMenu
	var items := menu.items.duplicate()
	if not Net.is_joinable() and Net.state != NetSession.State.SOLO:      # (alone, it opens the game first)
		items.erase(&"invite")
	if _ends_it():
		items[&"leave"] = "End it for everybody"
	menu.items = items
	menu.chosen.connect(_chosen)
	_draw_the_map()
	if stops_game:
		get_tree().paused = true
		Net.player_joined.connect(func(_who: NetPlayer) -> void: get_tree().paused = false)


## Where the run is, as far as the rules know it. Outside a run the map is only a road.
func _draw_the_map() -> void:
	var run := App.run
	if run == null or run.route == null or run.route.stops.size() < 2:
		return
	var long := maxf(run.route.buyer().metres, 1.0)
	var marks: Dictionary[float, String] = {}
	for stop: RunRoute.Place in run.route.stops:
		marks[stop.metres / long] = stop.title
	(%Map as UiRoute).marks = marks
	(%Map as UiRoute).here = run.truck.metres / long


func _exit_tree() -> void:
	super()
	if stops_game:
		get_tree().paused = false


func _chosen(id: StringName) -> void:
	match id:
		&"resume": close()
		&"invite":
			App.open_to_friends()
			push(INVITE)
		&"settings": push(SETTINGS)
		&"leave":
			if _ends_it():
				UiConfirm.ask(self, "End it for all?", "End it", _leave, "You are the host: when you leave, the game is over for everybody.")
			else:
				UiConfirm.ask(self, "Leave the game?", "Leave", _leave)


## The host takes the game with him.
func _ends_it() -> bool:
	return Net.is_host() and not Net.is_alone()


func _leave() -> void:
	close()
	App.to_menu()
