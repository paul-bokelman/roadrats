class_name WorldView
extends Node3D
## The road to look at: a camera drives along it at a truck's speed. tools/film.sh /abs/out.mp4 res://world/world_view.tscn
##   --seed=3  --metres=1200 (where it starts)  --kind=canyon (or at a kind of stretch; --nth=1 the second one)
##   --speed=20  --up=2.2  --aside=0  --turn=0 (degrees to the left)  --down=4 (degrees)  --over=80 (from above, looking ahead)
##   --evening=0.6 (0 midday, 1 golden hour)
##   --tour=/abs/folder  a picture of every stretch instead, from the seat and from above, then it quits (tools/shot.sh)
##   --stats  prints what is loaded and drawn; --bare  the land alone, nothing standing on it
##   --at=100,400,900  with --tour: pictures at these metres instead of every stretch; --high=25 how high the one from above is
## With the real truck: world_drive.tscn.

const KINDS: Array[String] = ["flats", "canyon", "climb", "hills", "ravine", "slot"]

var _args: Dictionary[String, String] = {}
var _metres := 0.0
var _speed := 20.0
var _frames := 0
var _worst := 0.0
var _sum := 0.0

@onready var _desert := $Desert as Desert
@onready var _camera := $Camera as Camera3D


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else ""
	_speed = _number("speed", 20.0)
	_camera.far = Desert.SIGHT
	($Air as DesertAir).evening = _number("evening", 0.0)
	_desert.bare = _args.has("bare")
	var began := Time.get_ticks_msec()
	_desert.build(int(_number("seed", 1.0)))
	if _args.has("stats"):
		print("built in %d ms, %d m, %s" % [Time.get_ticks_msec() - began, _desert.road.length, _desert.loaded()])
	_metres = _number("metres", 40.0)
	if _args.has("kind"):
		var nth := int(_number("nth", 0.0))
		for stretch: RoadStretch in _desert.road.stretches:
			if KINDS[stretch.kind] == _args["kind"]:
				if nth == 0:
					_metres += stretch.from
					break
				nth -= 1
	_begin()
	_place()
	_desert.prepare(_camera.global_position)
	if _args.has("tour"):
		_speed = 0.0
		_tour(_args["tour"])


## Before the first picture, when the desert is there.
func _begin() -> void:
	pass


## (Out of the seat: a low and a high look at each stretch, named by its number and kind.)
func _tour(folder: String) -> void:
	var number := 0
	var stretches := _desert.road.stretches
	if _args.has("at"):
		stretches = []
		for metres: String in _args["at"].split(","):
			stretches.append(RoadStretch.make(_desert.road.kind_at(float(metres)), 0.0))
			stretches[-1].from = float(metres)
	for stretch: RoadStretch in stretches:
		for look: Array in [["a", 0.3, 0.0], ["b", 0.68, 0.0], ["c", 0.35, 70.0]]:
			if _args.has("at") and look[0] == "b":
				continue
			_metres = stretch.from + stretch.length * float(look[1])
			_args["over"] = str(look[2] if look[2] == 0.0 or not _args.has("high") else _number("high", 70.0))
			_place()
			_desert.prepare(_camera.global_position)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var file := "%s/%02d_%s_%s.jpg" % [folder, number, KINDS[stretch.kind], look[0]]
			get_viewport().get_texture().get_image().save_jpg(file, 0.92)
		number += 1
	get_tree().quit()


func _process(delta: float) -> void:
	if _frames > 60:
		_worst = maxf(_worst, delta * 1000.0)
		_sum += delta * 1000.0
	_metres = minf(_metres + _speed * delta, _desert.road.length - 5.0)
	_place()
	_frames += 1
	if _args.has("stats"):
		if _frames % 300 == 0:
			print("%.0f m: %d draw calls, %d k triangles, %s, frame %.1f ms, slowest %.1f ms" % [_metres,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, _desert.loaded(), _sum / maxi(_frames - 60, 1), _worst])


func _place() -> void:
	var road := _desert.road
	var over := _number("over", 0.0)
	var here := road.at(_metres)
	var ahead := road.at(_metres + 9.0).origin
	if over > 0.0:
		var back := road.at(_metres - over * 0.9)
		_camera.look_at_from_position(back.origin + Vector3.UP * over, road.at(_metres + over * 0.7).origin)
		return
	var way := (ahead - here.origin).normalized()
	_camera.position = here.origin + Vector3.UP * _number("up", 2.2) + here.basis.x * _number("aside", 1.7)
	_camera.basis = Basis.looking_at(way) * Basis(Vector3.UP, deg_to_rad(_number("turn", 0.0))) * Basis(Vector3.RIGHT, -deg_to_rad(_number("down", 3.0)))


func _number(key: String, otherwise: float) -> float:
	return _args[key].to_float() if _args.has(key) else otherwise
