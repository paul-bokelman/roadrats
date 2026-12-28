extends Node3D
## A stop beside a road under the game's air, to judge it in. Places are in the stop's own metres (+z to the road).
##   tools/shot.sh /abs/out.png res://stops/stage.tscn --stop=diner --eye=0,1.6,12 --look=0,2,0 [--day=0.9] [--crew] [--fov=55]
##   tools/film.sh /abs/out.mp4 res://stops/stage.tscn --stop=diner --walk="30,2,16,0,3,0;4,1.6,4,1,1.5,-6" --seconds=8
## --day: 0 midday, 0.6 golden hour (--evening=1 is the same), 0.8 sunset, 0.9 dusk, 1 night. --desert=7 puts it at its place on the real road of that seed. A walk is a list of eye and look, six numbers each. --crew puts the four there, the keeper, and the rig with its cargo.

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
	($Air as DesertAir).day = args.get("day", str(args.get("evening", "0").to_float() * 0.6)).to_float()
	var things := Things.new()              # (what lies loose in a stop, and the statue, belong to one)
	things.name = "Things"
	add_child(things)
	var def := Content.find(&"stop", StringName(args.get("stop", "gas_station"))) as StopDef
	var stop := def.scene.instantiate() as Stop
	if args.has("desert"):
		_to_the_desert(args["desert"].to_int(), def.kind)
	_place.add_child(stop)                  # (once its place is where it stays: what lies loose in it doesn't move with it afterwards)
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


## The statue where it stands on the trailer, held still: nothing falls here.
func _load(trailer: Transform3D, deck: float) -> void:
	var statue := (load("res://cargo/statue.tscn") as PackedScene).instantiate() as Statue
	(statue.get_node(^"Body") as RigidBody3D).freeze = true
	$Crew.add_child(statue)
	statue.put_at(trailer.translated_local(statue.numbers.stands_at + Vector3.UP * (deck + 0.01)))


func _breathe(delta: float) -> void:
	for figure: Figure in _people:
		figure.pose(_people[figure].origin, _people[figure].basis.get_euler().y, Vector3.ZERO, delta)


func _look_of(whole: Node3D, at: Transform3D) -> void:
	var look := whole.get_node("Look") as Node3D
	whole.remove_child(look)
	whole.free()
	look.owner = null
	look.set_script(null)
	$Crew.add_child(look)
	look.global_transform = at

