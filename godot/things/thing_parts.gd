class_name ThingParts
extends RefCounted
## The parts of a thing's model that come and go with what is in it, found by their names, on every machine:
##   lid, cap      off as soon as somebody drinks from it, or anything has been taken out (a lid that turns stays: ThingLid)
##   spout, mouth  while it pours, the spout stands on its mouth
##   ThingDef.fills  how full it is
##   food with no such parts shrinks a little with every bite
## and ThingDef.empty_look, instead of all of it, once it is empty or drunk from.

var _cover: Node3D = null
var _opened := false
var _left := 0.0
var _spout: Node3D = null
var _carried := Transform3D.IDENTITY      ## the spout, when nothing is poured
var _mouth := Transform3D.IDENTITY
var _fills: Array[Node3D] = []
var _full: Array[Node3D] = []             ## its models, while there is something in it
var _empty: Node3D = null
var _adds := false
var _most := 0.0
var _bitten: Array[Node3D] = []           ## food's models: smaller with every bite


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
	if thing.def.work == ThingDef.Work.EAT and thing.def.gulp > 0.0 and _fills.is_empty():
		for model: Node in thing.look.get_children():
			if model is Node3D:
				_bitten.append(model as Node3D)


## Its other model comes after all that is looked for by name.
func add_empty(thing: Thing) -> void:
	for model: Node in thing.look.get_children():
		if model is Node3D:
			_full.append(model as Node3D)
	_empty = thing.def.empty_look.instantiate() as Node3D
	_empty.hide()
	thing.look.add_child(_empty)


func has_cover() -> bool:
	return _cover != null


## For good.
func uncover() -> void:
	_opened = true
	show_left(_left)


func show_left(left: float) -> void:
	_left = left
	if _empty != null:
		var full := left > 0.0 and not _opened      # (the full one has no inside to look into)
		_empty.visible = not full
		for model: Node3D in _full:
			model.visible = full
	if _cover != null:
		_cover.visible = left >= _most and not _opened
	for model: Node3D in _bitten:
		model.scale = Vector3.ONE * lerpf(Thing.TUNING.eaten_least, 1.0, clampf(left / maxf(_most, 0.001), 0.0, 1.0))
	var last := ceili(left / maxf(_most, 0.001) * _fills.size()) - 1
	for i in _fills.size():
		_fills[i].visible = i == last or _adds and i < last


func show_pouring(on: bool) -> void:
	if _spout != null:
		_spout.transform = _mouth if on else _carried
