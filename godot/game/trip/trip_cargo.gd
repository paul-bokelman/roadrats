class_name TripCargo
extends Node
## The cargo as the rules have it: strapped down it can't move; loose it slides, and may fall off. Use it to feed it, to fasten a
## strap, to put it back on the trailer; with a hand out, to undo a strap.
## (The box is a stand-in: TripPlace.CARGO. The cage and the tiger get their own scene, and what is here that they do themselves goes.)

var _place: TripPlace
var _use: Interactable
var _aboard := true                  ## host: what the rules were told
var _speed := Vector3.ZERO


func setup(place: TripPlace) -> void:
	_place = place
	_use = place.uses.offer(place.cargo, place.cargo, _handle)
	place.run.cage_changed.connect(_hold)
	place.run.cage_changed.connect(_say)
	place.run.mood_changed.connect(_on_mood)
	place.hands.changed.connect(_say)
	_hold()
	_say()


## Strapped, it is part of the trailer.
func _hold() -> void:
	if _place.cargo.is_mine:
		var tiger := _place.run.tiger
		_place.cargo.solid.freeze = tiger.straps > 0 and tiger.cage == RunTiger.Cage.ABOARD


func _say() -> void:
	var tiger := _place.run.tiger
	if _place.hands.item(_place.players.me()) == &"meat":
		_use.prompt = "Feed it"
	elif tiger.cage == RunTiger.Cage.OFF:
		_use.prompt = "Load it"
	elif tiger.door_open and tiger.in_cage:
		_use.prompt = "Shut the door"
	elif tiger.straps < RunTuning.standard().straps:
		_use.prompt = "Fasten a strap"
	else:
		_use.prompt = "%d straps hold" % tiger.straps


func _on_mood(mood: RunTiger.Mood) -> void:
	match mood:
		RunTiger.Mood.RESTLESS: _place.hud.say("It is getting hungry.")
		RunTiger.Mood.ANGRY: _place.hud.say("It shakes the cage!")
		RunTiger.Mood.OUT: _place.hud.say("It is out!")


# --- The host -----------------------------------------------------------------------------------------------------------

func _handle(by: Player, other: bool) -> void:
	var run := _place.run
	if other:
		run.undo_strap()
	elif _place.hands.item(by) == &"meat":
		if run.throw_meat():
			_place.hands.take(by)
	elif run.tiger.cage == RunTiger.Cage.OFF:
		_load(by)
	elif run.tiger.door_open and run.tiger.in_cage:
		run.shut_door()
		run.set_latch(true)
	else:
		run.fasten_strap()


func _load(by: Player) -> void:
	var trailer := _place.trailer
	if _place.cargo.global_position.distance_to(trailer.global_position) > _place.tuning.loads_within or trailer.is_tipped():
		_place.hud.tell(by, "Bring the trailer here.")
		return
	_place.cargo.put_on(trailer, Transform3D(Basis.IDENTITY, Vector3(0.0, trailer.deck_height + 0.01, 0.0)))


## Whether it is still on something of the rig, and how hard it hits the ground when it isn't.
func _physics_process(_delta: float) -> void:
	if _place == null or not Net.is_host() or _place.run.tiger.cage == RunTiger.Cage.GONE:
		return
	var cargo := _place.cargo
	var speed := cargo.true_velocity()
	if cargo.ride == null and not _aboard:
		_place.run.hit_cage((speed - _speed).length())
	_speed = speed
	var aboard := cargo.ride != null
	if aboard != _aboard:
		_aboard = aboard
		if aboard:
			_place.run.load_cage()
		else:
			_place.run.drop_cage(_place.way.metres(cargo.global_position))
	elif not aboard and cargo.is_resting() and absf(_place.way.metres(cargo.global_position) - _place.run.tiger.cage_at) > 1.0:
		_place.run.drop_cage(_place.way.metres(cargo.global_position))
