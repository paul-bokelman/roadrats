extends Node3D
## A stop beside a road under the game's air, to judge it in. Places are in the stop's own metres (+z to the road).
##   tools/shot.sh /abs/out.png res://stops/stage.tscn --stop=diner --eye=0,1.6,12 --look=0,2,0 [--evening=1] [--crew] [--fov=55]
##   tools/film.sh /abs/out.mp4 res://stops/stage.tscn --stop=diner --walk="30,2,16,0,3,0;4,1.6,4,1,1.5,-6" --seconds=8
## --desert=7 puts it at its place on the real road of that seed. A walk is a list of eye and look, six numbers each. --crew puts the four there, the keeper, and the rig with the tiger.

@onready var _camera := $Camera as Camera3D
@onready var _place := $Place as Node3D

var _eyes: PackedVector3Array = []
var _looks: PackedVector3Array = []
var _seconds := 8.0
var _gone := 0.0
var _people: Dictionary[Figure, Transform3D] = {}
var _cage := Transform3D.IDENTITY
var _tiger: TigerBody


func _ready() -> void:
	var args: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	($Air as DesertAir).evening = args.get("evening", "0").to_float()
	var def := Content.find(&"stop", StringName(args.get("stop", "gas_station"))) as StopDef
	var stop := def.scene.instantiate() as Stop
	_place.add_child(stop)
	if args.has("desert"):
		_to_the_desert(args["desert"].to_int(), def.kind)
	_seconds = args.get("seconds", "8").to_float()
	for part: String in args.get("walk", "%s,%s" % [args.get("eye", "14,1.6,22"), args.get("look", "0,2,-3")]).split(";"):
		var n := part.split_floats(",")
		_eyes.append(Vector3(n[0], n[1], n[2]))
		_looks.append(Vector3(n[3], n[4], n[5]))
	_camera.fov = args.get("fov", "55").to_float()
	if args.has("crew"):
		_stand_in(stop)
	_show(0.0)


func _to_the_desert(seed_to_use: int, kind: StringName) -> void:
	for flat: Node in [$Land, $MesaA, $MesaB]:
		flat.queue_free()
	var road := Road.make(seed_to_use)
	var id: StringName = {&"pit_stop": &"start", &"buyer": &"buyer"}.get(kind, &"stop_2")
	_place.global_transform = road.slot(id).place
	var desert := Desert.new()
	add_child(desert)
	desert.build(seed_to_use, _place.global_position)


func _process(delta: float) -> void:
	_breathe(delta)
	_gone += delta
	_show(clampf(_gone / _seconds, 0.0, 1.0) * (_eyes.size() - 1))


func _show(at: float) -> void:
	var i := mini(int(at), maxi(_eyes.size() - 2, 0))
	_camera.look_at_from_position(_place.global_transform * _along(_eyes, i, at - i), _place.global_transform * _along(_looks, i, at - i))


func _along(points: PackedVector3Array, i: int, share: float) -> Vector3:
	var last := points.size() - 1
	return points[i].cubic_interpolate(points[mini(i + 1, last)], points[maxi(i - 1, 0)], points[mini(i + 2, last)], share)


## The rig is only its looks here: nothing drives or falls.
func _stand_in(stop: Stop) -> void:
	var whole := (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	var behind := (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
	var truck := stop.parked(RigWay.nose_of(whole))
	var hitch := (whole.get_node("Hitch") as Node3D).position - (behind.get_node("Eye") as Node3D).position
	_look_of(whole, truck)
	var trailer := truck.translated_local(hitch)
	_load(trailer, behind.deck_height)
	_look_of(behind, trailer)
	var spots := stop.spots(StopSpot.CREW) + stop.spots(StopSpot.PHOTO)
	for i in 4:
		_person(i, spots[i].global_transform if i < spots.size() else truck.translated_local(Vector3(2.4, 0, -1.5 + i * 1.1)).rotated_local(Vector3.UP, 1.2))
	var keeper := stop.spot(StopSpot.KEEPER)
	if keeper != null:
		_person(4, keeper.global_transform)


func _person(slot: int, at: Transform3D) -> void:
	var figure := Figure.create(Outfit.for_slot(slot))
	$Crew.add_child(figure)
	_people[figure] = at


## The cage where it is strapped down, and the tiger in it.
func _load(trailer: Transform3D, deck: float) -> void:
	var numbers := load("res://tiger/cage_tuning.tres") as CageTuning
	_cage = trailer.translated_local(numbers.stands_at + Vector3(0.0, deck, 0.0))
	_look_of((load("res://tiger/tiger_cage.tscn") as PackedScene).instantiate() as Node3D, _cage)
	for along: float in numbers.straps_at:
		var strap := (load("res://tiger/cage_strap.tscn") as PackedScene).instantiate() as Node3D
		(strap.find_child("Slack", true, false) as Node3D).visible = false
		_look_of(strap, _cage.translated_local(Vector3(0.0, 0.0, along)))
	_tiger = TigerBody.new()
	_tiger.curl = 1.0
	_tiger.room = TigerCage.INSIDE
	$Crew.add_child(_tiger)


func _breathe(delta: float) -> void:
	for figure: Figure in _people:
		figure.pose(_people[figure].origin, _people[figure].basis.get_euler().y, Vector3.ZERO, delta)
	if _tiger != null:
		_tiger.stand_on(_cage)
		_tiger.watches = _cage.affine_inverse() * _camera.global_position
		_tiger.pose(Transform3D.IDENTITY, Vector3.ZERO, 0.0, 0.0, Tiger.Act.NONE, 0.0, 1.0, delta)


func _look_of(whole: Node3D, at: Transform3D) -> void:
	var look := whole.get_node("Look") as Node3D
	whole.remove_child(look)
	whole.free()
	look.owner = null
	look.set_script(null)
	$Crew.add_child(look)
	look.global_transform = at

