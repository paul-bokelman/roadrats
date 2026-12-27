class_name TripCargo
extends Node
## The cage and the tiger in a run: Cargo joins them to the rules and to the meat; here is the crew's side of it: whom it may hunt,
## knock over and kill, and what the crew is told.

var hatch: Socket:
	get:
		return _cargo.hatch

var _place: TripPlace
var _cargo := Cargo.new()


func setup(place: TripPlace) -> void:
	_place = place
	_cargo.name = "Cargo"
	add_child(_cargo)
	_cargo.setup(place.run, RunTuning.standard(), place.cargo, place.tiger, place.way.metres)
	_cargo.feeds_on(place.things)
	place.run.mood_changed.connect(_on_mood)
	place.tiger.hunts = _may_hunt
	place.tiger.knock = place.people.knock_down
	if Net.is_host():
		place.tiger.killed.connect(place.people.kill)


func _on_mood(mood: RunTiger.Mood) -> void:
	match mood:
		RunTiger.Mood.RESTLESS: _place.hud.say("It is getting hungry.")
		RunTiger.Mood.ANGRY: _place.hud.say("It shakes the cage!")
		RunTiger.Mood.OUT: _place.hud.say("It is out!")


func _may_hunt(who: Player) -> bool:
	var person := _place.person(who)
	return person != null and person.is_alive() and not _place.run.is_over()
