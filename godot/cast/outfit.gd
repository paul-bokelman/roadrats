class_name Outfit
extends RefCounted
## What a player looks like: one WearDef for each Place. It goes over the network as packed(), four short names.
##   figure.wear(Outfit.unpacked(whatever_came))

## The people at the stops: what each wears, by WearDef.Place.
const KEEPERS: Dictionary[StringName, Array] = {
	&"gas_station": [&"olive", &"attendant_cap", &"attendant_shirt", &"no_extra"],
	&"scrapyard": [&"grey", &"welding_mask", &"overalls", &"no_extra"],
	&"diner": [&"mustard", &"paper_hat", &"apron", &"no_extra"],
	&"stall": [&"plum", &"no_hat", &"loud_shirt", &"sunglasses"],
	&"buyer": [&"tan", &"wide_hat", &"pale_suit", &"moustache"],
}

var ids: Array[StringName] = []     ## by WearDef.Place


## What the player in this slot looks like until he chooses.
static func for_slot(slot: int) -> Outfit:
	var out := Outfit.new()
	for place: WearDef.Place in WearDef.Place.values():
		var all := choices(place)
		out.ids.append(all[slot % all.size() if place == WearDef.Place.COLOUR else 0].id)
	return out


static func for_keeper(who: StringName) -> Outfit:
	var out := Outfit.new()
	out.ids.assign(KEEPERS[who])
	return out


## Everything a player can choose for one place, in order.
static func choices(place: WearDef.Place) -> Array[WearDef]:
	var out: Array[WearDef] = []
	for each: Def in Content.all(&"wear"):
		if (each as WearDef).place == place and not (each as WearDef).keepers:
			out.append(each as WearDef)
	out.sort_custom(func(a: WearDef, b: WearDef) -> bool: return a.order < b.order)
	return out


func worn(place: WearDef.Place) -> WearDef:
	return Content.find(&"wear", ids[place]) as WearDef


## Puts it where it belongs, instead of what was there. Returns itself.
func with(id: StringName) -> Outfit:
	var def := Content.find(&"wear", id) as WearDef
	if def != null:
		ids[def.place] = id
	return self


func packed() -> PackedStringArray:
	return PackedStringArray(ids)


## From another machine or a file, so it may be anything: what isn't known stays as it is for this slot.
static func unpacked(from: Variant, slot := 0) -> Outfit:
	var out := for_slot(slot)
	if from is PackedStringArray:
		for id: String in (from as PackedStringArray).slice(0, out.ids.size()):
			var def := Content.find(&"wear", StringName(id)) as WearDef
			if def != null and not def.keepers:
				out.with(def.id)
	return out
