class_name ThingLid
extends Node3D
## The lid of something that opens: whoever uses it opens or shuts it. What lies in it when it is shut is shut in: it is out of
## sight and out of physics, goes where the box goes, and is back where it lay when somebody opens it.

const SECONDS := 0.25

var is_open := false
var use := Interactable.new()

var _box: Thing
var _model: Node3D
var _solids: Array[CollisionShape3D] = []
var _shut: Array[Transform3D] = []
var _inside: Dictionary[Thing, Transform3D] = {}


func setup(box: Thing) -> void:
	_box = box
	var piece := box.def.lid.instantiate()
	_model = Node3D.new()
	_model.position = box.def.hinge
	box.look.add_child(_model)
	for part: Node in piece.get_children():
		part.owner = null
		piece.remove_child(part)
		var solid := part as CollisionShape3D
		if solid != null:
			box.solid.add_child(solid)
			solid.name = "Lid%d" % _solids.size()
			solid.position += box.def.hinge
			_solids.append(solid)
			_shut.append(solid.transform)
		else:
			_model.add_child(part)
	piece.free()
	use.name = "Interactable"
	use.prompt = "Open"
	box.solid.add_child(use)
	use.used.connect(func(_by: Node) -> void: turn(not is_open))


## Host.
func turn(on: bool) -> void:
	if on:
		Net.tell_all(self, &"let_out", [])
	else:
		var there: Array = []
		var back := _box.place().affine_inverse()
		var room := HoldPose.box(_box.solid).grow(-0.03)
		for thing: Thing in Thing.all:
			if thing != _box and thing.is_free() and thing.ride == _box.ride and thing.lid == null and room.has_point(back * thing.middle()):
				there.append([thing, back * thing.place()])
		Net.tell_all(self, &"shut_in", [there])
	show_open(on)


func shut_in(there: Array) -> void:
	for one: Array in there:
		var thing := one[0] as Thing
		if thing != null and not _inside.has(thing):
			_inside[thing] = one[1]
			thing.stow()


func let_out() -> void:
	for thing: Thing in _inside:
		if is_instance_valid(thing):
			thing.unstow(_box, _inside[thing])
	_inside.clear()


func tell_newcomer(id: int) -> void:
	var there: Array = []
	for thing: Thing in _inside:
		there.append([thing, _inside[thing]])
	Net.tell(id, self, &"shut_in", [there])


## On every machine.
func show_open(on: bool) -> void:
	if on == is_open:
		return
	is_open = on
	use.prompt = "Shut" if on else "Open"
	var turned := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(_box.def.opens) if on else 0.0), _box.def.hinge) * Transform3D(Basis.IDENTITY, -_box.def.hinge)
	for i in _solids.size():
		_solids[i].transform = turned * _shut[i]
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_model, ^"rotation:x", deg_to_rad(_box.def.opens) if on else 0.0, SECONDS)
	Audio.play(&"impact_soft", _box.global_position, 0.5)
