extends Node
## The start menu to look at, with friends who aren't there.
##   tools/shot.sh /abs/out.png res://menu/menu_film.tscn [--crew=4] [--bare] [--seed=1] [--from=.. --at=..] --frames=90

const NAMES: Array[String] = ["You", "Bartholomew the Third", "Sam", "Mo"]

var place: TripPlace
var menu: StartMenu

var _args: Dictionary[String, String] = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	App.begin()
	App.game.next_seed = _args.get("seed", "1").to_int()
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	place = App.game.here as TripPlace
	place.desert.prepare(place.truck.global_position)
	for slot in range(1, _args.get("crew", "1").to_int()):
		var friend := NetPlayer.make(slot + 1, slot, NAMES[slot])
		Net.players[friend.id] = friend
		Net.player_joined.emit(friend)
	menu = StartMenu.new()
	menu.name = "Menu"
	place.add_child(menu)
	menu.setup(place)
	if _args.has("bare"):
		menu.screen.hide()
