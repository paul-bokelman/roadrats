class_name TripCargo
extends Node
## The statue in a run. cargo/'s Cargo tells the rules what happens to it (a rope off or on, sliding off, heaved back up, a piece
## snapped off, gone for good); here is only what the crew is told about it.

var rig: Cargo                       ## the statue, its ropes and the rules, joined

var _place: TripPlace
var _aboard := true
var _roped := 0


func setup(place: TripPlace) -> void:
	_place = place
	rig = Cargo.new()
	rig.name = "Cargo"
	add_child(rig)
	rig.setup(place.run, place.cargo, place.trailer, place.way.metres)
	rig.place_roped(place.run.statue.roped)
	_aboard = place.run.statue.aboard
	_roped = place.run.statue.roped
	place.run.statue_changed.connect(_on_statue)


## (A rope that comes off is seen and heard, a friend may have done it; the last one lets it walk.)
func _on_statue() -> void:
	var statue := _place.run.statue
	if statue.lost:
		return
	if _aboard and not statue.aboard:
		_place.hud.say("The statue fell off! Go back and heave it up.")
	elif statue.aboard and statue.roped == 0 and _roped > 0:
		_place.hud.say("The statue is loose! Rope it down.")
	_aboard = statue.aboard
	_roped = statue.roped
