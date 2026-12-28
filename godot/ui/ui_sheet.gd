extends Node
## Every screen, the HUD over the brightest and the darkest ground, the loading cover and the sign, each drawn into a
## picture of its own in one run of Godot (a run is dear when many wait for one):
##   tools/shot.sh /abs/folder/none.png res://ui/ui_sheet.tscn --to=/abs/folder --frames=100000 [--wide]
## It ends by itself; the picture shot.sh asks for never comes.

const SIZE := Vector2i(1280, 720)
const WIDE := Vector2i(1707, 720)          ## what a 2560x1080 screen is to the interface

var _size := SIZE
const SCREENS: Array[String] = ["start_screen", "pause_menu", "settings_screen", "outfit_screen", "join_screen", "invite_screen", "credits_screen", "results_screen"]
const SETTLES := 4.0                    ## seconds: the receipt has been read out, the photo has landed

var _rooms: Dictionary[String, SubViewport] = {}


func _ready() -> void:
	var to := ""
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--to="):
			to = option.trim_prefix("--to=")
		if option == "--wide":
			_size = WIDE
	for i in SCREENS.size():
		var screen := (load("res://ui/screens/%s.tscn" % SCREENS[i]) as PackedScene).instantiate() as UiScreen
		_room(SCREENS[i], "sand" if i % 2 == 0 else "night").add_child(screen)
		if screen is ResultsScreen:
			_end(screen as ResultsScreen)
		if screen is PauseMenu:                # (half way down a road with five stops on it)
			var map := screen.get_node(^"%Map") as UiRoute
			map.marks = {0.0: "Little Hope", 0.22: "Totally Legal", 0.47: "Mostly Fixed", 0.71: "Nothing To See Here", 1.0: "The buyer"}
			map.here = 0.56
	for ground: String in ["sand", "night"]:
		var hud := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
		_room("hud_" + ground, ground).add_child(hud)
		HudSample.fill(hud)
	var moment := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	_room("hud_title", "sky").add_child(moment)
	moment.show_title("Dead Horse Valley", "one statue for the buyer, by sundown")
	moment.set_aim(UiCrosshair.Aim.HAND)
	var holds := (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	_room("hud_grip", "sand").add_child(holds)
	holds.set_aim(UiCrosshair.Aim.GRIP)
	holds.set_power(0.6)                    # (while he winds up a throw, and only then)
	var cover := (load("res://ui/hud/loading_cover.tscn") as PackedScene).instantiate() as LoadingCover
	_room("loading", "grey").add_child(cover)
	cover.cover("The desert is being laid out")
	_sign(_room("sign", "sky"))
	await get_tree().create_timer(SETTLES).timeout
	await RenderingServer.frame_post_draw
	for title: String in _rooms:
		_rooms[title].get_texture().get_image().save_png(to.path_join(title + ".png"))
	get_tree().quit()


func _room(title: String, ground: String) -> SubViewport:
	var room := SubViewport.new()
	room.size = _size
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	room.own_world_3d = true
	add_child(room)
	var behind := ColorRect.new()
	behind.color = UiLook.GROUNDS[ground]
	behind.set_anchors_preset(Control.PRESET_FULL_RECT)
	room.add_child(behind)
	_rooms[title] = room
	return room


## A delivery with a few things wrong with it, and its photo.
func _end(results: ResultsScreen) -> void:
	var ending := RunEnding.new()
	ending.lines.append(RunEnding.Line.new("The statue", "Most of him", 600))
	ending.lines.append(RunEnding.Line.new("Loose pieces", "His head, in a bucket", 150))
	ending.lines.append(RunEnding.Line.new("Daylight", "An hour to spare", 200))
	ending.total = 950
	ending.rank = RunEnding.RANKS[2]
	results.show_ending(ending, true)
	var snapshot := (load("res://menu/snapshot.tscn") as PackedScene).instantiate() as Snapshot
	results.get_node(^"Root").add_child(snapshot)
	var picture := Image.create(460, 345, false, Image.FORMAT_RGB8)
	picture.fill(UiLook.GROUNDS["sky"])
	await get_tree().create_timer(1.8).timeout
	snapshot.show_picture(ImageTexture.create_from_image(picture), ending.rank)


## The start menu's sign, alone on flat sand under a plain sun.
func _sign(room: SubViewport) -> void:
	room.get_child(0).queue_free()
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = UiLook.GROUNDS["sky"]
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = UiLook.GROUNDS["sky"]
	world.environment.ambient_light_energy = 0.7
	room.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -30.0, 0.0)
	sun.shadow_enabled = true
	room.add_child(sun)
	var sand := UiWorldSign.slab(Vector2(60.0, 60.0), PaintBox.Kind.SCRAP, UiLook.GROUNDS["sand"], true, 1)
	sand.rotation_degrees.x = -90.0
	room.add_child(sand)
	var board := UiWorldSign.new()
	room.add_child(board)
	board.show_words("ROAD RATS", "PLAY", PackedStringArray(["INVITE", "OUTFIT", "SETTINGS", "QUIT"]))
	board.lit = 0
	var camera := Camera3D.new()
	camera.fov = 50.5
	room.add_child(camera)
	camera.look_at_from_position(Vector3(1.6, 1.5, 6.0), Vector3(1.6, 1.7, 0.0))
