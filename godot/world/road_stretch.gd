class_name RoadStretch
extends RefCounted
## One part of a road: what it is like and what must happen on it.

enum Kind { FLATS, CANYON, CLIMB, HILLS, RAVINE, SLOT }

var kind: Kind
var length: float
var event := &""                 ## &"stampede", &"dust_devil", &"ravine"
var slot := &""                  ## &"start", &"stop_1".., &"buyer"
var from := 0.0                  ## where it begins, metres along the road
var paved := true


static func make(new_kind: Kind, new_length: float, new_event := &"", new_slot := &"") -> RoadStretch:
	var out := RoadStretch.new()
	out.kind = new_kind
	out.length = new_length
	out.event = new_event
	out.slot = new_slot
	return out
