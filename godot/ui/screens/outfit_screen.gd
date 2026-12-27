class_name OutfitScreen
extends UiScreen
## What he wears: a colour, a hat, a top, one extra. He is the picture beside it, and everything shows on him at once. Colours
## that a friend holds are crossed out.

signal picked(id: StringName)

const PLACES: Dictionary[WearDef.Place, NodePath] = {
	WearDef.Place.COLOUR: ^"%Colour", WearDef.Place.HAT: ^"%Hat", WearDef.Place.TOP: ^"%Top", WearDef.Place.EXTRA: ^"%Extra",
}

var _offered: Dictionary[WearDef.Place, Array] = {}


func _ready() -> void:
	super()
	offer(Outfit.for_slot(0), [])
	for place: WearDef.Place in PLACES:
		_row(place).changed.connect(func(value: Variant) -> void: picked.emit((_offered[place][value as int] as WearDef).id))
	(%Back as UiButton).pressed.connect(close)


## worn: what he has on now. taken: the colours of the others.
func offer(worn: Outfit, taken: Array[StringName]) -> void:
	for place: WearDef.Place in PLACES:
		var all := Outfit.choices(place)
		_offered[place] = all
		if place == WearDef.Place.COLOUR:
			_show_colours(all, taken)
		else:
			(_row(place) as UiChoice).options = PackedStringArray(all.map(func(each: WearDef) -> String: return each.title))
		_row(place).value = all.find_custom(func(each: WearDef) -> bool: return each.id == worn.ids[place])


func _show_colours(all: Array[WearDef], taken: Array[StringName]) -> void:
	var row := _row(WearDef.Place.COLOUR) as UiSwatches
	var held := PackedInt32Array()
	for i in all.size():
		if all[i].id in taken:
			held.append(i)
	row.colours = PackedColorArray(all.map(func(each: WearDef) -> Color: return each.colour))
	row.taken = held


func _row(place: WearDef.Place) -> UiRow:
	return get_node(PLACES[place]) as UiRow
