class_name NetPlayer
extends RefCounted
## Somebody in the session. In solo there is one: you.

const NOWHERE := -1

var id := 1            ## who they are on the network this session (the host is 1)
var slot := 0          ## which member of the crew, from 0; NOWHERE: no place
var name := ""
var key := ""          ## who they are every time they play: "steam:<id>" or "name:<name>". Only the host knows it
var outfit := PackedStringArray()     ## what they chose to look like, in every place of this session (Players); empty: nothing yet


static func make(the_id: int, the_slot: int, the_name: String, the_key := "") -> NetPlayer:
	var player := NetPlayer.new()
	player.id = the_id
	player.slot = the_slot
	player.name = the_name
	player.key = the_key
	return player


## The lowest slot nobody has, or NOWHERE.
static func free_slot(taken: Array[int], slots: int) -> int:
	for free: int in slots:
		if free not in taken:
			return free
	return NOWHERE


## Where somebody sits: their own slot if it is kept for them and free, then one kept for nobody, then any. NOWHERE: all taken.
## kept: key -> slot, for this run's players, here or not.
static func pick_slot(who: String, taken: Array[int], kept: Dictionary[String, int], slots: int) -> int:
	if kept.has(who) and kept[who] not in taken:
		return kept[who]
	var unkept := free_slot(taken + kept.values(), slots)
	return unkept if unkept != NOWHERE else free_slot(taken, slots)


## Two players here can have the same name: the second is somebody else.
static func own_key(wanted: String, used: Array[String]) -> String:
	var number := 1
	var found := wanted
	while found in used:
		number += 1
		found = "%s#%d" % [wanted, number]
	return found


## A name fit to show: one line, not too long, never empty.
static func clean_name(raw: String, longest: int) -> String:
	var name_left := raw.strip_escapes().strip_edges().left(longest)
	return name_left if not name_left.is_empty() else "Player"
