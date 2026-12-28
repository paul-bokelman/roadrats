class_name Finds
extends Node3D
## Every find of a run, put out on the road's places for them: one of these in the place, on every machine. The seed alone
## says which find lies where and whose lamp is on, so nothing is sent.
##   finds.setup(road, seed)      finds.all()

const LIT := 2                     ## at most this many have a lamp left on

var _all: Array[Find] = []


## A find on each of the road's places for them, by its kind and the run's seed.
func setup(road: Road, seed_to_use: int) -> void:
	var places: Array[Transform3D] = []
	var kinds: Array[StringName] = []
	for slot: RoadSlot in road.finds():
		places.append(slot.place)
		kinds.append(slot.kind)
	put_out(places, kinds, seed_to_use)


## A find on each place (the middle of its flat ground, +Z towards its track), of the kind asked for there.
func put_out(places: Array[Transform3D], kinds: Array[StringName], seed_to_use: int) -> void:
	for find: Find in _all:
		find.queue_free()
	_all.clear()
	var defs := choose(kinds, seed_to_use)
	for i: int in defs.size():
		var find := defs[i].scene.instantiate() as Find
		find.id = defs[i].id
		find.name = String(defs[i].id)
		add_child(find)
		find.global_transform = places[i]
		_all.append(find)
	for i: int in lit(defs.size(), seed_to_use):
		_all[i].lit = true


func all() -> Array[Find]:
	return _all


## Which find lies on each place: of its kind while there are any, and never the same one twice while there are others.
static func choose(kinds: Array[StringName], seed_to_use: int) -> Array[FindDef]:
	var rng := _dice(seed_to_use)
	var piles: Dictionary[StringName, Array] = {}
	var out: Array[FindDef] = []
	for kind: StringName in kinds:
		if piles.values().all(func(pile: Array) -> bool: return pile.is_empty()):
			piles = _piles(rng)
		var pile: Array = piles.get(kind, [])
		if pile.is_empty():
			for other: Array in piles.values():
				if other.size() > pile.size():
					pile = other
		out.append(pile.pop_back() as FindDef)
	return out


## Which of so many finds have their lamp on: one or two.
static func lit(count: int, seed_to_use: int) -> Array[int]:
	var rng := _dice(seed_to_use + 1)
	var out: Array[int] = []
	while out.size() < mini(rng.randi_range(1, LIT), count):
		var one := rng.randi_range(0, count - 1)
		if one not in out:
			out.append(one)
	return out


static func _dice(seed_to_use: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_to_use * 7919 + 4177
	return rng


## Every find by kind, each pile shuffled.
static func _piles(rng: RandomNumberGenerator) -> Dictionary[StringName, Array]:
	var piles: Dictionary[StringName, Array] = {}
	for def: FindDef in Content.all(&"find"):
		if not piles.has(def.kind):
			piles[def.kind] = []
		piles[def.kind].insert(rng.randi_range(0, piles[def.kind].size()), def)
	return piles
