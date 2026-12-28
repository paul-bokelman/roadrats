class_name LootTable
extends Resource
## What may lie at a find beside the road, and how often: things/loot.tres (Things.LOOT). A spot says only how big a thing it
## has room for; which things are that big is in their defs. Whoever lays a find out gives the dice, so a seed gives the same.
##   Things.LOOT.fill([&"small", &"small", &"two_hands"], rng) -> [&"beans", &"", &"plank"]      (&"": nothing lies there)

const HINTS: Dictionary[StringName, ThingDef.Size] = {
	&"small": ThingDef.Size.ONE_HAND, &"two_hands": ThingDef.Size.TWO_HANDS, &"heavy": ThingDef.Size.HEAVY}

@export var often: Dictionary[StringName, float] = {}    ## a thing's id: how often it turns up, against the others of its size
@export var nothing := 0.25                              ## of the spots stay empty
@export var once: Array[StringName] = []                 ## at most one of these at a find


## What lies at one spot. hint: `small`, `two_hands` or `heavy`. Where nothing is that big, the next size down.
func pick(hint: StringName, rng: RandomNumberGenerator, without: Array[StringName] = []) -> StringName:
	if rng.randf() < nothing:
		return &""
	return _one(hint, rng, without)


## A whole find, spot by spot. Never empty; none of `once` twice.
func fill(hints: Array[StringName], rng: RandomNumberGenerator) -> Array[StringName]:
	var found: Array[StringName] = []
	var had: Array[StringName] = []
	for hint: StringName in hints:
		var id := pick(hint, rng, had)
		found.append(id)
		if id in once:
			had.append(id)
	if not hints.is_empty() and found.all(func(id: StringName) -> bool: return id == &""):
		var spot := rng.randi_range(0, hints.size() - 1)
		found[spot] = _one(hints[spot], rng, had)
	return found


func _one(hint: StringName, rng: RandomNumberGenerator, without: Array[StringName]) -> StringName:
	assert(HINTS.has(hint), "a loot spot is 'small', 'two_hands' or 'heavy', not '%s'" % hint)
	var size: int = HINTS[hint]
	while size >= 0:
		var ids: Array[StringName] = []
		var weights := PackedFloat32Array()
		for id: StringName in often:
			var def := Content.find(&"thing", id) as ThingDef
			if def != null and def.size == size and id not in without and often[id] > 0.0:
				ids.append(id)
				weights.append(often[id])
		if not ids.is_empty():
			return ids[rng.rand_weighted(weights)]
		size -= 1
	return &""
