extends Node
## The start menu to look at, with friends who aren't there.
##   tools/shot.sh /abs/out.png res://menu/menu_film.tscn [--crew=4] [--bare] [--outfit=cowboy_hat,polo [--slot=2]] [--play] [--seed=1] [--sun=130] [--day=0.8] [--hud] [--eye=9,1.5,6 --look=0,1.5,2 --wide=45] --frames=90
## --eye, --look: another first view, seen from the truck. --day: DesertAir.day (0 midday, 0.6 golden hour, 0.8 sunset, 1 night).
## --hud: no menu, but everything the HUD can show, over the place.
## --play --teach: after Play, a rope is worked loose and the tank is run nearly dry: the three things the HUD teaches.
## --screen=pause_menu: no menu, but that screen of `ui/screens`, over the place.

const NAMES: Array[String] = ["You", "Bartholomew the Third", "Sam", "Wolfeschlegelsteinhausenberger M"]
const TEACH_EVERY := 11.0               ## seconds between what is taught, in the film of it
const JOLTS := 40
const JOLT := 0.1
const ROPES := 8                        ## more than there can be

var place: TripPlace
var menu: StartMenu

var _args: Dictionary[String, String] = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	App.begin()
	App.game.next_seed = _args.get("seed", "1").to_int()
	App.to_menu()
	if App.game.here == null:
		await Net.place_started
	place = App.game.here as TripPlace
	place.desert.prepare(place.truck.global_position)
	for slot in range(1, _args.get("crew", "1").to_int()):
		var friend := NetPlayer.make(slot + 1, slot, NAMES[slot])
		Net.players[friend.id] = friend
		Net.player_joined.emit(friend)
	menu = place.get_node(^"Menu") as StartMenu
	if _args.has("sun"):
		menu.tuning.sun_turned = _args["sun"].to_float()
		menu._light(1.0)
	if _args.has("eye"):
		menu.tuning.from = _point("eye")
		menu.tuning.at = _point("look")
		menu.tuning.fov = _args.get("wide", str(menu.tuning.fov)).to_float()
	var wardrobe := place.get_node(^"Wardrobe") as Wardrobe
	if _args.has("hud"):
		menu.screen.hide()
		menu.board.hide()
		place.hud.hud.show()
		HudSample.fill(place.hud.hud)
	if _args.has("screen"):                # (as in a run: over the world, dimmed)
		menu.screen.hide()
		menu.board.hide()
		var screen := (load("res://ui/screens/%s.tscn" % _args["screen"]) as PackedScene).instantiate() as UiScreen
		place.hud.add_child(screen)
		if screen is ResultsScreen:
			var ending := RunEnding.new()
			ending.lines.append(RunEnding.Line.new("The statue", "Most of him", 600))
			ending.lines.append(RunEnding.Line.new("Daylight", "An hour to spare", 200))
			ending.total = 800
			ending.rank = RunEnding.RANKS[2]
			(screen as ResultsScreen).show_ending(ending, true)
	if _args.has("bare"):
		menu.screen.hide()
	if _args.has("outfit"):
		if _args.has("slot"):                  # (as that friend sees it)
			menu.camera.show_one(menu.crew.place_of(_args["slot"].to_int() + 1), menu.crew.cushion_of(_args["slot"].to_int() + 1))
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
	if _args.has("teach"):                  # (what teaches the ropes and the gas, made to happen: "get in" comes by itself)
		await get_tree().create_timer(TEACH_EVERY).timeout
		var lashing := Lashing.of(place.cargo)
		for jolt in JOLTS:
			if range(ROPES).all(func(rope: int) -> bool: return lashing.looseness(rope) < TripHud.TEACH_LOOSE):
				lashing.jolt(JOLT)
				await get_tree().physics_frame
		await get_tree().create_timer(TEACH_EVERY).timeout
		place.run.truck.gas = RunTuning.standard().tank * RunTuning.standard().coughs_below * 0.8
		place.run.truck_changed.emit()
		place.truck.turn_engine(true)


## (The run's clock would set it back.)
func _process(_delta: float) -> void:
	if _args.has("day") and place != null:
		(place.get_node(^"Air") as DesertAir).day = _args["day"].to_float()


func _point(option: String) -> Vector3:
	var numbers := _args[option].split_floats(",")
	return Vector3(numbers[0], numbers[1], numbers[2])
