class_name RunSounds
extends SoundPart
## The run's big moments (the hero sounds), and what the rules say of truck, money and stops.

var _run: Run
var _truck: Truck
var _trailer: Trailer
var _sounds: TruckSounds
var _stops: Array[StopSounds] = []
var _me := ""
var _cash := 0
var _gas := 0.0
var _damage := 0.0
var _boiled := false
var _was_empty := false
var _arrived := 0                          ## the last stop that had its note
var _quiet_for := 0.0
var _towed := true
var _left: Array[String] = []
var _in_cage := true
var _dead := false


func setup(run: Run, truck: Truck, trailer: Trailer, sounds: TruckSounds, stops: Array[StopSounds], me: String) -> void:
	_run = run
	_truck = truck
	_trailer = trailer
	_sounds = sounds
	_stops = stops
	_me = me
	_cash = run.cash
	_gas = run.truck.gas
	_damage = run.truck.damage
	_was_empty = run.truck.is_empty()
	_in_cage = run.tiger.in_cage
	run.stage_changed.connect(_on_stage_changed)
	run.ended.connect(_on_ended)
	run.cage_changed.connect(_on_cage_changed)
	run.person_changed.connect(_on_person_changed)
	run.cash_changed.connect(_on_cash_changed)
	run.truck_changed.connect(_on_truck_changed)
	run.changed.connect(_mind_gas)
	run.keeper_angered.connect(func(stop: int) -> void: _stops[stop].speaks())


# --- Hero sounds -------------------------------------------------------------------------------------------------------

func _on_stage_changed(stage: Run.Stage) -> void:
	if stage == Run.Stage.ROAD and _run.last_stop == 0:
		Audio.hero(&"hero_start")


func _on_ended(_ending: RunEnding) -> void:
	Audio.hero(&"hero_delivered" if _run.stage == Run.Stage.DELIVERED else &"hero_lost")


func _on_cage_changed() -> void:
	if _in_cage and not _run.tiger.in_cage:
		Audio.hero(&"hero_wrong")
	_in_cage = _run.tiger.in_cage


func _on_person_changed(who: String) -> void:
	var person := _run.person(who)
	if person == null:
		return
	if person.is_left and who not in _left:
		_left.append(who)
		Audio.hero(&"hero_wrong")
	elif not person.is_left:
		_left.erase(who)
	if who == _me and person.is_alive() == _dead:
		_dead = not person.is_alive()
		if _dead:
			after(T.ghost_after, func() -> void: Audio.hero(&"hero_ghost"))


func look(delta: float) -> void:
	if _run == null:
		return
	var towed := _trailer.truck != null
	if _towed and not towed and _truck.velocity.length() > 1.0:
		Audio.hero(&"hero_wrong")
	_towed = towed
	# First the engine stops, and it is quiet, and the metal ticks. Then the note.
	var stop := _run.stop_here()
	var rests := stop > _arrived and _truck.velocity.length() < 0.2
	_quiet_for = _quiet_for + delta if rests else 0.0
	if _quiet_for > T.arrives_after:
		if Audio.hero(&"hero_arrive") or _quiet_for > T.arrives_after * 3.0:      # (another may just have sounded)
			_arrived = stop


# --- Truck and money -------------------------------------------------------------------------------------------------------

func _on_truck_changed() -> void:
	var truck := _run.truck
	_sounds.steams(truck.is_steaming())
	if truck.boiled and not _boiled:
		_sounds.bursts()
	if truck.is_empty() and not _was_empty:
		_sounds.coughs()
	if truck.damage < _damage:
		for i in 3:
			after(i * 0.7, func() -> void: Audio.play(&"wrench", _sounds.at_engine()))
	_boiled = truck.boiled
	_was_empty = truck.is_empty()
	_damage = truck.damage


func _mind_gas() -> void:
	if _run.truck.gas > _gas + 1.0:
		var stop := _run.stop_here()
		if stop > 0:
			_stops[stop].pumps(_truck)
		else:
			var pours := Audio.loop(&"water_pour", _truck, 1.0)
			after(2.0, func() -> void: pours.end(0.3))
	_gas = _run.truck.gas


func _on_cash_changed(cash: int) -> void:
	var stop := _run.stop_here()
	if cash != _cash and stop >= 0 and stop < _stops.size():
		_stops[stop].pays(cash > _cash)
	_cash = cash
