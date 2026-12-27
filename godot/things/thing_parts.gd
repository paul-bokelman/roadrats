class_name ThingParts
extends RefCounted
## The parts of a thing's model that come and go with what is in it, found by their names, on every machine:
##   lid, cap      off as soon as anything has been taken out (a lid that turns stays: ThingLid)
##   spout, mouth  while it pours, the spout stands on its mouth
##   ThingDef.fills  how full it is

var _cover: Node3D = null
var _spout: Node3D = null
var _carried := Transform3D.IDENTITY      ## the spout, when nothing is poured
var _mouth := Transform3D.IDENTITY
var _fills: Array[Node3D] = []
var _adds := false
var _most := 0.0


func _init(thing: Thing) -> void:
	_most = thing.def.amount
	_adds = thing.def.fills_add
	_cover = thing.look.find_child("cap", true, false) as Node3D
	if _cover == null and thing.def.opens == 0.0 and _most > 0.0:
		_cover = thing.look.find_child("lid", true, false) as Node3D
	_spout = thing.look.find_child("spout", true, false) as Node3D
	if _spout != null:
		_carried = _spout.transform
		_mouth = (thing.look.find_child("mouth", true, false) as Node3D).transform
	for called: StringName in thing.def.fills:
		_fills.append(thing.look.find_child(called, true, false) as Node3D)


func has_cover() -> bool:
	return _cover != null


func show_left(left: float) -> void:
	if _cover != null:
		_cover.visible = left >= _most
	var last := ceili(left / maxf(_most, 0.001) * _fills.size()) - 1
	for i in _fills.size():
		_fills[i].visible = i == last or _adds and i < last


func show_pouring(on: bool) -> void:
	if _spout != null:
		_spout.transform = _mouth if on else _carried
