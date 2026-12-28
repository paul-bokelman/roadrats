class_name Content
## Every Def in the game, found by folder. Adding content = adding a .tres file; nothing to register.
##   Content.all(&"stop")  Content.find(&"stop", &"gas_station")

## kind: the folder its .tres files live in. A new kind of content gets a line here:
##   &"stop": "res://stops/defs"   and a class StopDef extending Def.
const KINDS: Dictionary[StringName, String] = {
	&"stop": "res://stops/defs",
	&"find": "res://finds/defs",
	&"thing": "res://things/defs",
	&"wear": "res://cast/wear",
	&"pill": "res://effects/defs",
}

static var _cache: Dictionary[StringName, Dictionary] = {}


static func all(kind: StringName) -> Array[Def]:
	var out: Array[Def] = []
	out.assign(_load(kind).values())
	return out


static func find(kind: StringName, id: StringName) -> Def:
	return _load(kind).get(id)


static func ids(kind: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_load(kind).keys())
	return out


## What is wrong with the content files (empty = fine). The tests run this.
static func problems() -> PackedStringArray:
	var out := PackedStringArray()
	for kind: StringName in KINDS:
		for file: String in _files(KINDS[kind]):
			var def := load(KINDS[kind].path_join(file)) as Def
			if def == null:
				out.append("%s/%s is not a Def" % [kind, file])
			elif def.id != StringName(file.get_basename()):
				out.append("%s/%s: its id is '%s', which must match the file name" % [kind, file, def.id])
			elif def.title.is_empty():
				out.append("%s/%s has no title" % [kind, file])
	return out


static func _load(kind: StringName) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	assert(KINDS.has(kind), "no such kind of content: %s" % kind)
	var found: Dictionary = {}
	for file: String in _files(KINDS[kind]):
		var def := load(KINDS[kind].path_join(file)) as Def
		if def != null:
			found[def.id] = def
	_cache[kind] = found
	return found


## The .tres files of a folder, sorted (list_directory also works in an exported game; its order isn't fixed).
static func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for entry: String in ResourceLoader.list_directory(dir):
		if entry.ends_with(".tres"):
			out.append(entry)
	out.sort()
	return out
