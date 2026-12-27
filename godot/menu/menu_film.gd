extends Node
## The start menu to look at, with friends who aren't there.
##   tools/shot.sh /abs/out.png res://menu/menu_film.tscn [--crew=4] [--bare] [--outfit=cowboy_hat,polo [--slot=2]] [--play] [--seed=1] [--from=.. --at=..] --frames=90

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
	var wardrobe := Wardrobe.new()
	wardrobe.name = "Wardrobe"
	place.add_child(wardrobe)
	wardrobe.setup(place.players)
	menu.setup(place, wardrobe)
	if _args.has("bare"):
		menu.screen.hide()
	if _args.has("outfit"):
		if _args.has("slot"):                  # (as that friend sees it)
			menu.camera.show_one(menu.tuning.place(_args["slot"].to_int()), menu.tuning.cushion[_args["slot"].to_int()])
			menu.screen.hide()
			return
		(menu.screen.get_node(^"%Outfit") as UiButton).pressed.emit()
		for id: String in _args["outfit"].split(",", false):
			wardrobe.choose(StringName(id))
	if _args.has("play"):
		await get_tree().create_timer(1.0, true, true).timeout
		menu.screen.play.emit()
		for player: Player in Player.everyone:          # (their own machines would do this)
			if player.puppet != null:
				var feet := menu.tuning.stands[player.slot]
				player.yaw = deg_to_rad(menu.tuning.looks[player.slot])
				if feet.y > 0.5:
					player.put_on(place.truck, Transform3D(Basis.IDENTITY, feet))
				else:
					player.put_at(Transform3D(Basis.IDENTITY, place.truck.global_transform * feet))
