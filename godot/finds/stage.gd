extends Node3D
## A find on flat desert under the game's air, to judge it in. Places are in the find's own metres (+z to its track).
##   tools/shot.sh /abs/out.png res://finds/stage.tscn --find=nose_dive --eye=5,1.6,9 --look=0,1,0 [--day=0.6] [--crew] [--lit] [--fov=55]
##   tools/film.sh /abs/out.mp4 res://finds/stage.tscn --find=nose_dive --walk="0,1.8,60,0,1,0;4,1.6,6,0,1,0" --seconds=8
## A walk is a list of eye and look, six numbers each. --crew stands the truck on the track and two people at the find.
## --all=wreck shows every find of that kind in a row (15 m apart), --all= every find. --day: 0 midday, 0.6 golden hour,
## 0.9 dusk, 1 night. --desert=7 --place=2 is the real land of that seed with all its finds, seen from its third one;
## with --road=60 from the driver's seat 60 m before that find's board
## (a film drives on to --to=5 m before it: at 15 m/s, --seconds=3.7).

const APART := 15.0

@onready var _camera := $Camera as Camera3D
@onready var _place := $Place as Node3D

var _eyes: PackedVector3Array = []
var _looks: PackedVector3Array = []
var _seconds := 8.0
var _gone := 0.0
var _people: Dictionary[Figure, Transform3D] = {}


func _ready() -> void:
	var args: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	($Air as DesertAir).day = args.get("day", "0").to_float()
	if args.has("desert"):
		_to_the_desert(args["desert"].to_int(), args.get("place", "0").to_int(), args)
	else:
		_on_the_flat(args)
	_seconds = args.get("seconds", "8").to_float()
	for part: String in args.get("walk", "%s,%s" % [args.get("eye", "7,1.7,11"), args.get("look", "0,1.2,0")]).split(";"):
		var n := part.split_floats(",")
		_eyes.append(Vector3(n[0], n[1], n[2]))
		_looks.append(Vector3(n[3], n[4], n[5]))
	_camera.fov = args.get("fov", "55").to_float()
	if args.has("crew"):
		_stand_in()
	_show(0.0)


func _on_the_flat(args: Dictionary[String, String]) -> void:
	var defs: Array[Def] = [Content.find(&"find", StringName(args.get("find", "")))]
	if args.has("all"):
		defs = Content.all(&"find").filter(func(def: FindDef) -> bool: return args["all"].is_empty() or def.kind == StringName(args["all"]))
	for i: int in defs.size():
		var find := (defs[i] as FindDef).scene.instantiate() as Find
		_place.add_child(find)
		find.position.x = (i - (defs.size() - 1) * 0.5) * APART
		find.lit = args.has("lit") or ($Air as DesertAir).day >= 0.8
		if defs.size() == 1:                              # (its board, as it stands at the road: here beside the track)
			var board := (defs[i] as FindDef).sign.instantiate() as Node3D
			_place.add_child(board)
			board.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(9.0, 0.0, 15.0))


## The real land of a seed and every find on it; the eye is given from the place of one of them.
func _to_the_desert(seed_to_use: int, place: int, args: Dictionary[String, String]) -> void:
	for flat: Node in [$Land, $MesaA]:
		flat.queue_free()
	var road := Road.make(seed_to_use)
	var finds := Finds.new()
	add_child(finds)
	finds.setup(road, seed_to_use)
	for i: int in finds.all().size():
		var slot := road.finds()[i]
		print("find %d: %s (%s) at %d m along the road, %d m off it%s" % [i, finds.all()[i].id, slot.kind, slot.metres, road.distance(slot.place.origin), ", lit" if finds.all()[i].lit else ""])
	finds.lights(($Air as DesertAir).day >= 0.8)
	_place.global_transform = road.finds()[place].place
	if args.has("road"):            # (from the driver's seat, so many metres before the find's board)
		var board := finds.signs()[place].global_position
		var here := _place.global_transform.affine_inverse()
		var mark := here * (board + Vector3.UP * 3.0)
		var back := args["road"].to_float()
		var steps := PackedStringArray()
		for i: int in (int((back - args.get("to", str(back)).to_float()) / 10.0) + 1):      # (a film drives on: --to=5 ends 5 m before the board)
			var seat := here * (road.at(road.nearest(board) - back + i * 10.0).origin + Vector3.UP * 2.0)
			steps.append("%f,%f,%f,%f,%f,%f" % [seat.x, seat.y, seat.z, mark.x, mark.y, mark.z])
		args["walk"] = ";".join(steps)
	var desert := Desert.new()
	add_child(desert)
	desert.build(seed_to_use, _place.global_position)
	_camera.far = Desert.SIGHT


func _process(delta: float) -> void:
	for figure: Figure in _people:
		figure.pose(_people[figure].origin, _people[figure].basis.get_euler().y, Vector3.ZERO, delta)
	_gone += delta
	_show(clampf(_gone / _seconds, 0.0, 1.0) * (_eyes.size() - 1))


func _show(at: float) -> void:
	var i := mini(int(at), maxi(_eyes.size() - 2, 0))
	_camera.look_at_from_position(_place.global_transform * _along(_eyes, i, at - i), _place.global_transform * _along(_looks, i, at - i))


func _along(points: PackedVector3Array, i: int, share: float) -> Vector3:
	var last := points.size() - 1
	return points[i].cubic_interpolate(points[mini(i + 1, last)], points[maxi(i - 1, 0)], points[mini(i + 2, last)], share)


## The truck is only its looks here: nothing drives or falls.
func _stand_in() -> void:
	var truck := (load("res://truck/truck.tscn") as PackedScene).instantiate()
	var look := truck.get_node_or_null(^"Look") as Node3D
	if look != null:
		truck.remove_child(look)
		look.owner = null
		look.set_script(null)
		$Crew.add_child(look)
		look.global_transform = _place.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-7.0, 0.0, 10.7))
	truck.free()
	for i: int in 2:
		var figure := Figure.create(Outfit.for_slot(i))
		$Crew.add_child(figure)
		_people[figure] = _place.global_transform * Transform3D(Basis(Vector3.UP, 0.5 - i * 1.0), Vector3(-4.4 + i * 8.6, 0.0, 3.0 - i * 0.8))
