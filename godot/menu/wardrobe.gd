class_name Wardrobe
extends Node
## What everybody wears, in every place: this machine's player gets what he wore last time (his own file), and no two hold the
## same colour. The host decides: whoever asks for a colour that is taken gets the next free one.

signal changed                        ## somebody wears something else

const FILE := "outfit"
const VERSION := 1

var folder := Settings.path.get_base_dir()       ## where the player's file is. "": nothing is saved (tests, pictures)
var wanted: Outfit                    ## what this machine's player chose; his colour may be another meanwhile

var _players: Players


## In TripJoins.join.
static func open(players: Players) -> Wardrobe:
	var wardrobe := Wardrobe.new()
	wardrobe.name = "Wardrobe"
	players.get_parent().add_child(wardrobe)
	wardrobe.setup(players)
	return wardrobe


## Dresses him as last time. On every machine, once the players are there.
func setup(players: Players) -> void:
	_players = players
	for id: int in players.of_id:
		_watch(players.of_id[id])
	players.child_entered_tree.connect(func(child: Node) -> void:
		if child is Player:
			_watch(child as Player))
	wanted = _read()
	_ask()


## This machine's player puts something else on.
func choose(id: StringName) -> void:
	wanted.with(id)
	_write()
	_ask()


## The colours his friends hold.
func taken() -> Array[StringName]:
	return _taken_beside(Net.my_id())


func ask_dress(packed: Variant) -> void:
	var player := _players.of_id.get(Net.asking) as Player
	if player == null:
		return
	var outfit := Outfit.unpacked(packed, player.slot)
	outfit.with(free_colour(outfit.ids[WearDef.Place.COLOUR], _taken_beside(Net.asking)))
	Net.tell_all(player, &"hear_outfit", [outfit.packed()])


## The colour itself, or the next in the list that nobody holds.
static func free_colour(colour: StringName, held: Array[StringName]) -> StringName:
	var all := Outfit.choices(WearDef.Place.COLOUR)
	var first := all.find_custom(func(each: WearDef) -> bool: return each.id == colour)
	for i in all.size():
		var next := all[(first + i) % all.size()].id
		if next not in held:
			return next
	return colour


func _taken_beside(id: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for other: int in _players.of_id:
		if other != id:
			out.append(_players.of_id[other].outfit.ids[WearDef.Place.COLOUR])
	return out


func _watch(player: Player) -> void:
	player.dressed.connect(changed.emit)


func _ask() -> void:
	Net.ask_host(self, &"ask_dress", [wanted.packed()])


# --- The player's file ---

func _read() -> Outfit:
	var slot := Net.me().slot
	if folder == "":
		var before := Net.me().outfit
		return Outfit.unpacked(before, slot) if not before.is_empty() else Outfit.for_slot(slot)
	var ids := PackedStringArray()
	var saved: Variant = Save.new(folder).read(FILE, VERSION).get("wears")
	if saved is Array:
		for id: Variant in saved as Array:
			ids.append(str(id))
	return Outfit.unpacked(ids, slot)


func _write() -> void:
	if folder != "":
		Save.new(folder).write(FILE, VERSION, {"wears": Array(wanted.packed())})
