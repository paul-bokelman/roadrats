class_name ThingLid
extends Node3D
## The lid of something that opens (ThingUse: whoever uses it), the "lid" of its model and the shape called "Lid".
## What lies in it when it is shut is shut in: it is out of sight and out of physics, goes where the box goes, and is back where
## it lay when somebody opens it.

const SECONDS := 0.25

var is_open := false

var _box: Thing
var _model: Node3D
var _solid: CollisionShape3D
var _shut: Transform3D
var _inside: Dictionary[Thing, Transform3D] = {}


func setup(box: Thing) -> void:
	_box = box
	_model = box.look.find_child("lid", true, false) as Node3D
	_solid = box.solid.get_node("Lid") as CollisionShape3D
	_shut = _solid.transform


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
	var turned := deg_to_rad(_box.def.opens) if on else 0.0
	_solid.transform = Transform3D(Basis(Vector3.RIGHT, turned), _model.position) * Transform3D(Basis.IDENTITY, -_model.position) * _shut
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_model, ^"rotation:x", turned, SECONDS)
	Audio.knock(_box.def.made_of(), _box.global_position, 0.3)
