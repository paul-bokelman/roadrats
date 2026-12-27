class_name TruckRadio
extends Node3D
## The radio in the truck's dash. Its left knob is on, turned down, off; its right one goes through the stations. Whoever sits
## in the cab turns them by looking at one and pressing use. The host decides; every machine plays the same (MusicClock).

enum Power { OFF, ON, QUIET }

const STAND_IN := preload("res://radio/stand_in_radio.tscn")
const KNOBS: Array[String] = ["radio_knob_L", "radio_knob_R"]       ## in the truck's model
const PROMPTS: Array[String] = ["Turn on the radio", "Turn it down", "Turn off the radio"]
const CAB := AABB(Vector3(-0.95, 0.6, 0.5), Vector3(1.9, 2.1, 1.7))  ## seen from the truck

var power := Power.OFF
var station := 0
var turns := 0                           ## of the dial, since the run began
var stations: Array[Station] = []
var on_dial := 0                         ## how many the host has
var sound := RadioSound.new()
var uses: Array[Interactable] = []       ## the two knobs

var _truck: Truck
var _tuning := RadioTuning.standard()
var _knobs: Array[Node3D] = []
var _rest: Array[float] = []             ## how they are turned in the model
var _marks: Array[Marker3D] = []         ## where they are on the truck itself, not on what is drawn


func setup(truck: Truck, clock: MusicClock, draw: int) -> void:
	_truck = truck
	stations = Station.all(draw, _tuning)
	on_dial = stations.size()
	add_child(sound)
	sound.setup(_tuning, clock, stations)
	_find_knobs()
	for i in 2:
		var mark := Marker3D.new()
		mark.name = ["RadioPower", "RadioDial"][i]
		mark.position = _seen_from_look(_knobs[i])
		truck.add_child(mark)
		_marks.append(mark)
		var use := Interactable.new()
		use.name = ["Power", "Dial"][i]
		use.seen_at = mark
		add_child(use)
		uses.append(use)
	uses[1].prompt = "Change the station"
	uses[0].used.connect(func(by: Node) -> void: _turn(by as Player, 0))
	uses[1].used.connect(func(by: Node) -> void: _turn(by as Player, 1))
	if Net.is_host():
		Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"hear", [power, station, turns, on_dial, null]))
	_show()


func is_on() -> bool:
	return power != Power.OFF


## Host: it plays quietly by itself, as in the menu. Whoever likes turns it off.
func play_quietly() -> void:
	Net.tell_all(self, &"hear", [Power.QUIET, station, turns, on_dial, null])


## The knob he looks at from his seat, or null.
func looked_at(by: Player) -> Interactable:
	if by == null or by.seat == null or Truck.here(by) != _truck:
		return null
	var best: Interactable = null
	var least := deg_to_rad(_tuning.looks_at_degrees)
	for i in 2:
		var off := by.facing().angle_to(_truck.now * _marks[i].position - by.eyes())
		if off < least and uses[i].can_use(by):
			least = off
			best = uses[i]
	return best


# --- The host decides ------------------------------------------------------------------------------------------------------

func _turn(by: Player, knob: int) -> void:
	if by == null or by.seat == null or Truck.here(by) != _truck:
		return
	if knob == 0:
		Net.tell_all(self, &"hear", [(power + 1) % Power.size(), station, turns, on_dial, by])
	elif is_on():
		Net.tell_all(self, &"hear", [power, (station + 1) % on_dial, turns + 1, on_dial, by])


# --- On every machine ---------------------------------------------------------------------------------------------------------

## by: whose hand it was. null: nobody's, it has been like that (he came late, or it is the menu).
func hear(the_power: int, the_station: int, the_turns: int, how_many: int, by: Player) -> void:
	var quietly := by == null
	on_dial = how_many
	if the_station != station or the_turns != turns:
		sound.retune(the_station, the_turns, quietly)
	if the_power != power:
		sound.switch_on(the_power != Power.OFF, quietly)
	if not quietly:
		(by.look as PlayerFigure).touch(_knobs[0 if the_power != power else 1])
	power = the_power as Power
	station = the_station
	turns = the_turns
	_show()


func _show() -> void:
	uses[0].prompt = PROMPTS[power]
	uses[1].enabled = is_on()
	sound.source.level = _tuning.quiet if power == Power.QUIET else 0.0


func _process(delta: float) -> void:
	var shown := _truck.shown_transform()
	global_transform = shown * Transform3D(Basis.IDENTITY, (_marks[0].position + _marks[1].position) * 0.5)
	var ears := get_viewport().get_camera_3d()
	if ears != null:
		var at := shown.affine_inverse() * ears.global_position
		sound.source.open = 1.0 - clampf(at.distance_to(at.clamp(CAB.position, CAB.end)) / _tuning.walls_metres, 0.0, 1.0)
	var turned: Array[float] = [-power * _tuning.knob_turns, -turns * _tuning.knob_turns]
	for i in 2:
		_knobs[i].rotation.z = move_toward(_knobs[i].rotation.z, _rest[i] + turned[i], _tuning.knob_turns / _tuning.knob_seconds * delta)


# --- The knobs -------------------------------------------------------------------------------------------------------------------

func _find_knobs() -> void:
	if _truck.look.find_child(KNOBS[0], true, false) == null:
		_truck.look.add_child(STAND_IN.instantiate())
	for called: String in KNOBS:
		var knob := _truck.look.find_child(called, true, false) as Node3D
		_knobs.append(knob)
		_rest.append(knob.rotation.z)


## Where a part of the look is, seen from the truck.
func _seen_from_look(part: Node3D) -> Vector3:
	var at := part.transform
	var over := part.get_parent() as Node3D
	while over != _truck.look:
		at = over.transform * at
		over = over.get_parent() as Node3D
	return at.origin
