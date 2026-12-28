class_name StopSounds
extends PlaceSounds
## One stop. From far (PlaceSounds): what flaps, turns and bangs there in the wind. While somebody is near: its rooms,
## and what is paid and done there. And its pump going up, which is heard from far.

const LOOPS: Dictionary[StringName, StringName] = {         ## something in the stop's scene by the start of its name -> its loop
	&"IceBox": &"fridge_hum", &"SodaMachine": &"fridge_hum", &"SignGas": &"neon_buzz", &"SignDiner": &"neon_buzz",
	&"Meat": &"flies", &"TyreHeap": &"flies",
}
const FAR: Dictionary[StringName, StringName] = {           ## the same -> what goes on there and carries to the road
	&"StallAwning": &"awning_flap", &"Parasol": &"awning_flap", &"Windsock": &"awning_flap", &"TankTower": &"windpump",
}
const SPEAKS: Dictionary[StringName, StringName] = {        ## the same -> what it says in a gust, now and then
	&"Sign": &"sign_squeak", &"GasCanopy": &"tin_creak", &"RoofPan": &"tin_creak", &"PicnicShelter": &"tin_creak",
	&"TinShed": &"tin_creak", &"TinFence": &"tin_creak", &"LeanTo": &"tin_creak", &"Hangar": &"tin_creak",
	&"TyreTower": &"spanner_chime", &"Bunting": &"awning_flap",
}
const UP := 2.5                            ## metres over a thing's foot: where its sound hangs

var _stop: Stop
var _kind := &""
var sign_here: Node3D = null
var _keeper: Node3D = null
var _loops: Array[SoundLoop] = []
var _is_near := false
var _scrap_in := 3.0


func setup(stop: Stop, kind: StringName) -> void:
	_stop = stop
	_kind = kind
	_keeper = stop.spot(StopSpot.KEEPER)
	stop.pump_blew.connect(_on_pump_blew)
	stop.bell_rang.connect(func(at: Vector3) -> void: Audio.play(&"counter_bell", at))
	stop.wreck_fell.connect(func(at: Vector3) -> void: Audio.play(&"truck_crash", at, 1.0, 0.7))
	stop.plane_leaving.connect(func(plane: Node3D) -> void: Audio.loop(&"plane_engine", plane).to(1.0, 2.0))       # (it ends with the plane)
	var signs := stop.find_children("Sign*", "Node3D", true, false)
	sign_here = signs[0] as Node3D if not signs.is_empty() else null
	for begins: StringName in LOOPS:
		var found := stop.find_children(String(begins) + "*", "Node3D", true, false)
		if not found.is_empty():
			_loops.append(Audio.loop(LOOPS[begins], found[0]))
	var place := hang(stop)
	for begins: StringName in FAR:
		for found: Node in stop.find_children(String(begins) + "*", "Node3D", true, false):
			goes_on(place, FAR[begins], _over(place, found as Node3D))
	for begins: StringName in SPEAKS:
		for found: Node in stop.find_children(String(begins) + "*", "Node3D", true, false):
			if SPEAKS[begins] != &"awning_flap" or place.loops.is_empty():
				speaks(place, SPEAKS[begins], _over(place, found as Node3D))


func _over(place: Voices, thing: Node3D) -> Node3D:
	return spot(place, place.centre.to_local(thing.global_position) + Vector3.UP * UP)


func look(delta: float) -> void:
	super(delta)
	if _stop == null:
		return
	var here := ears()
	var near := here.distance_to(_stop.global_position) < T.stop_near
	if near != _is_near:
		_is_near = near
		for sound: SoundLoop in _loops:
			sound.to(T.room if near else 0.0, 1.0)
	if not near:
		return
	if _kind == &"scrapyard":
		_scrap_in -= delta
		if _scrap_in < 0.0:
			_scrap_in = any(T.scrap_every)
			var at := _stop.global_transform * Vector3(randf_range(-14.0, 14.0), 2.0, randf_range(-12.0, 2.0))
			Audio.play(&"tin_creak" if randf() < 0.6 else &"spanner_chime", at, T.scrap)


## The boom, and what burns there afterwards.
func _on_pump_blew(at: Vector3) -> void:
	Audio.play(&"pump_explode", at)
	var place := Node3D.new()
	place.position = _stop.to_local(at)
	_stop.add_child(place)
	var fire := Audio.loop(&"pump_fire", place)
	fire.to(1.0, 0.6)
	after(T.pump_burns, func() -> void: fire.to(T.pump_smoulders, T.pump_burns * 0.5), place)


## Money changed hands here.
func pays(earned: bool) -> void:
	var at := (_keeper if _keeper != null else _stop as Node3D).global_position + Vector3.UP
	Audio.play(&"money" if earned else &"coins", at)
	after(0.5, func() -> void: Audio.play(&"till", at, 0.8))


## Gas goes into the truck at the pump.
func pumps(truck: Truck) -> void:
	var at := truck.global_position
	Audio.play(&"nozzle", at)
	var run := Audio.loop(&"pump_run", truck)
	run.to(1.0, 0.2)
	after(T.pump_seconds, func() -> void:
		run.end(0.2)
		Audio.play(&"pump_ding", at))
