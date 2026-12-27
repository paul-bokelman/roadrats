class_name TripCargo
extends Node
## The cage and the tiger in a run: Cargo joins them to the rules; here are the crew's side of it (whom it may hunt, knock over and
## kill) and its meat, which is a Thing like any other: thrown in or put through the hatch it feeds it, anywhere else it lures it.
## (A bridge: Cargo knows only its own Meat. When it takes Things, all that is about meat here goes.)

const MEAT := &"meat"
const LOOKS_EVERY := 12              ## steps
const HATCH := Vector3(0.0, 1.15, 0.39)           ## seen from the cage
const INSIDE := Vector3(0.0, 0.45, 0.39)      ## clear of the hatch, or that would catch it again

var hatch := Socket.new()

var _place: TripPlace
var _cargo := Cargo.new()
var _steps := 0
var _fed: Array[Thing] = []          ## host: in the cage, and the rules have heard of it


func setup(place: TripPlace) -> void:
	_place = place
	_cargo.name = "Cargo"
	add_child(_cargo)
	_cargo.setup(place.run, RunTuning.standard(), place.cargo, place.tiger, place.way.metres)
	hatch.name = "TakesMeat"
	hatch.takes = [MEAT]
	hatch.prompt = "Feed it"
	hatch.position = HATCH
	place.cargo.add_child(hatch)
	place.run.mood_changed.connect(_on_mood)
	place.tiger.hunts = _may_hunt
	place.tiger.knock = place.people.knock_down
	if Net.is_host():
		hatch.filled.connect(_on_filled)
		place.tiger.killed.connect(place.people.kill)
		place.tiger.came_in.connect(_on_came_in)
		place.tiger.ate.connect(func(what: Node3D) -> void:
			if what is Thing:
				place.things.take_away(what as Thing))


func _physics_process(_delta: float) -> void:
	_steps += 1
	if _place == null or _steps % LOOKS_EVERY != 0:
		return
	hatch.enabled = _place.cargo.hatch_open
	if Net.is_host():
		_mind_the_meat()
		_mind_its_place()


func _on_mood(mood: RunTiger.Mood) -> void:
	match mood:
		RunTiger.Mood.RESTLESS: _place.hud.say("It is getting hungry.")
		RunTiger.Mood.ANGRY: _place.hud.say("It shakes the cage!")
		RunTiger.Mood.OUT: _place.hud.say("It is out!")


# --- The host -----------------------------------------------------------------------------------------------------------

func _may_hunt(who: Player) -> bool:
	var person := _place.person(who)
	return person != null and person.is_alive() and not _place.run.is_over()


## The piece he had is gone, and one falls through the hatch.
func _on_filled(_thing: Thing, _by: Player) -> void:
	var cage := _place.cargo
	_place.things.put_out(MEAT, cage.in_frame() * Transform3D(Basis.IDENTITY, INSIDE), Vector3.DOWN, cage.ride)


func _on_came_in() -> void:
	for thing: Thing in Thing.all:
		if thing.kind == MEAT and thing not in _fed and _place.cargo.holds(thing.global_position):
			_fed.append(thing)


func _mind_the_meat() -> void:
	var tiger := _place.tiger
	_fed = _fed.filter(func(each: Variant) -> bool: return is_instance_valid(each))
	for thing: Thing in Thing.all:
		if thing.kind != MEAT or thing in _fed:
			continue
		tiger.offer_meat(thing)
		if thing.is_free() and _place.cargo.holds(thing.global_position) and tiger.inside and (not tiger.wants_out or _place.cargo.door_open) \
				and _place.run.throw_meat():
			_fed.append(thing)
			tiger.smells(thing)


## Something has put it elsewhere (a pill that swaps places): it is out though nobody opened the door, or in behind a shut one.
func _mind_its_place() -> void:
	var says := _place.run.tiger
	if says.in_cage != _place.tiger.inside and (says.in_cage or not says.door_open):
		_place.run.move_tiger(_place.tiger.inside)
