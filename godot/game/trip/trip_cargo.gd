class_name TripCargo
extends Node
## The cage and the tiger in a run: Cargo joins them to the rules and to the meat; here is the crew's side of it: whom it may hunt
## and kill, and what the crew is told. Its blows are its own (Hits): the rules hear of whoever lies there from TripPeople.

var hatch: Socket:
	get:
		return _cargo.hatch

var _place: TripPlace
var _cargo := Cargo.new()
var _off := false
var _straps := 0
var _was_out := false
var _all_dead := false               ## host


func setup(place: TripPlace) -> void:
	_place = place
	_cargo.name = "Cargo"
	add_child(_cargo)
	_cargo.setup(place.run, RunTuning.standard(), place.cargo, place.tiger, place.way.metres)
	_cargo.feeds_on(place.things)
	place.run.mood_changed.connect(_on_mood)
	place.run.cage_changed.connect(_on_cage)
	_off = _lies_off()
	_straps = place.run.tiger.straps
	place.tiger.hunts = _may_hunt
	if Net.is_host():
		place.tiger.killed.connect(place.people.kill)
		place.run.person_changed.connect(func(_who: String) -> void:
			_all_dead = _all_dead or not place.run.crew.any(func(each: RunPerson) -> bool: return each.here and each.is_alive()))
		place.run.turned_up.connect(_on_turned_up)


func _on_mood(mood: RunTiger.Mood) -> void:
	match mood:
		RunTiger.Mood.RESTLESS: _place.hud.say("The tiger is getting hungry. It wants meat.")
		RunTiger.Mood.ANGRY: _place.hud.say("The tiger is shaking the cage! Feed it.")
		RunTiger.Mood.OUT: _place.hud.say("The tiger is out! Meat in the cage lures it back.")
		RunTiger.Mood.CALM: pass
	if _was_out and mood != RunTiger.Mood.OUT and _place.run.tiger.door_open:
		_place.hud.say("The tiger is back in. Shut the door!")
	_was_out = mood == RunTiger.Mood.OUT


## (A strap that comes off is only heard, a friend may have done it; but the last one lets the cage slide.)
func _on_cage() -> void:
	var tiger := _place.run.tiger
	if _lies_off() and not _off:
		_place.hud.say("The cage slid off! Go back and heave it on." if tiger.in_cage else "The cage slid off!")
	elif tiger.straps == 0 and _straps > 0 and tiger.cage == RunTiger.Cage.ABOARD:
		_place.hud.say("The cage is loose! Tie it down.")
	_off = _lies_off()
	_straps = tiger.straps


func _lies_off() -> bool:
	return _place.run.tiger.cage == RunTiger.Cage.OFF


## Everybody was dead: they start anew with the tiger in its cage, or it would kill them all again. Not in one that lies far
## behind: the run would be lost at once.
func _on_turned_up(_who: String) -> void:
	var tiger := _place.run.tiger
	if _all_dead and tiger.cage == RunTiger.Cage.ABOARD and not tiger.in_cage:
		_cargo.shut_in()
	_all_dead = false


func _may_hunt(who: Player) -> bool:
	var person := _place.person(who)
	return person != null and person.is_alive() and not _place.run.is_over()
