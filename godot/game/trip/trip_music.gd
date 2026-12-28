class_name TripMusic
extends Node
## Joins the music to the run (radio/): puts the radio into the truck and the music into the stops, and says how good the
## reception is, whether it is a moment for a rare piece, and which knob he looks at.

const LOOKS_EVERY := 0.25               ## seconds
const VOICE_NEAR := 15.0                ## metres
const ROOM := "DinerBox"                 ## around the jukebox
const DOOR := Vector3(2.25, 1.2, 3.0)   ## in the room
const POCKET_RADIO := preload("res://kit/stops/pocket_radio.tscn")

var clock := MusicClock.new()
var radio := TruckRadio.new()
var rare := RarePieces.new()
var places: Array[PlaceMusic] = []

var _place: TripPlace
var _air: DesertAir
var _since := 0.0


func setup(place: TripPlace) -> void:
	_place = place
	process_physics_priority = Traveller.PRIORITY + 1      # (after truck and player have moved: at speed a step is a hand's breadth)
	_air = place.get_node("Air") as DesertAir
	clock.name = "Clock"
	radio.name = "Radio"
	rare.name = "Rare"
	for child: Node in [clock, radio, rare]:
		add_child(child)
	radio.setup(place.truck, clock, place.the_seed)
	Audio.hero_started.connect(func(_id: StringName) -> void: rare.make_way())
	var tuning := RadioTuning.standard()
	for stop: Stop in place.stops:
		var jukebox := stop.spot(StopSpot.JUKEBOX)
		var table := stop.spot(StopSpot.RADIO)
		if jukebox != null:
			var music := _put(stop, jukebox.global_transform * Vector3(0.0, 0.8, -0.3), &"diner", tuning.jukebox, tuning.jukebox_waits)
			var room := stop.get_node(ROOM) as Node3D
			music.stand_in(room.transform * AABB(Vector3(-5.1, 0.0, -3.0), Vector3(10.2, 3.1, 6.0)), room.transform * DOOR)
		elif table != null:
			var prop := POCKET_RADIO.instantiate() as Node3D
			prop.rotation.y = PI            # (a mark looks along -Z, a kit piece's front is +Z)
			table.add_child(prop)
			_put(stop, prop.global_position, &"stall", tuning.pocket, tuning.pocket_waits)


func _put(stop: Stop, at: Vector3, group: StringName, reach: MusicReach, waits: Vector2) -> PlaceMusic:
	var music := PlaceMusic.create(group, reach, waits, clock, _place.the_seed, RadioTuning.standard())
	stop.add_child(music)
	music.global_position = at
	places.append(music)
	return music


func _physics_process(delta: float) -> void:
	if _place == null:
		return
	var me := _place.players.me()
	if me != null and me.local != null:
		me.local.at_hand = radio.looked_at(me)
	_since += delta
	if _since >= LOOKS_EVERY:
		_since = 0.0
		_look_around()


func _look_around() -> void:
	var road := _place.way.road
	var metres := road.nearest(_place.truck.global_position)
	radio.sound.reception = Reception.at(road.kind_at(metres), metres, absf(metres - road.slot(&"ravine").metres), clock.seconds)
	var now := rare.moment
	now.speed = absf(_place.truck.forward_speed())
	now.evening = maxf(_air.evening, metres / road.length)        # (late on the way is late in the day)
	now.to_place = INF
	for slot: RoadSlot in _place.way.slots:
		now.to_place = minf(now.to_place, absf(slot.metres - metres))
	now.other_music = radio.is_on() or places.any(func(music: PlaceMusic) -> bool: return music.is_playing())
	now.crisis = _is_crisis()
	now.voices = _hears_somebody()


func _is_crisis() -> bool:
	if not _place.run.statue.aboard or _place.trailer.truck == null or _place.truck.is_tipped():
		return true
	return _place.run.crew.any(func(each: RunPerson) -> bool:
		return each.here and (each.state != RunPerson.State.UP or each.is_left))


func _hears_somebody() -> bool:
	var me := _place.players.me()
	for id: int in _place.players.of_id:
		var player := _place.players.of_id[id]
		if Net.voice.is_talking(id) and (me == null or player.global_position.distance_to(me.global_position) < VOICE_NEAR):
			return true
	return false
