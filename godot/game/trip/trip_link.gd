class_name TripLink
extends Node
## The Run and its copies. The host owns it, tells it what the rig and the crew do, and sends it on when it has changed (twice
## a second for what creeps, at once for the rest). Everybody listens to the same signals on `run`.

var run: Run
var just_came: Dictionary[String, bool] = {}   ## host: who has come in and isn't beside the others yet (TripPeople)

var _place: TripPlace
var _tuning: TripTuning
var _since := 0.0
var _worked := 0.0                   ## the engine's load, summed over the time since the last report
var _send := false


func setup(place: TripPlace) -> void:
	_place = place
	_tuning = place.tuning
	var crew: Array[String] = []
	if Net.is_host():
		Net.kept_slots.clear()
		for member: NetPlayer in Net.crew():
			crew.append(TripPlace.who_is(member))
			_keep(member)
		Net.player_ready.connect(_on_player_ready)
		Net.player_left.connect(func(member: NetPlayer) -> void: run.leave(TripPlace.who_is(member)))
	run = Run.start(place.way.route(), crew, place.the_seed, RunTuning.standard())
	run.changed.connect(func() -> void: _send = true)
	_send = true


## Host: his place in the run is his when he comes back.
func _keep(member: NetPlayer) -> void:
	Net.kept_slots[member.key] = member.slot


## Host: somebody came late, and his copy of the place stands.
func _on_player_ready(id: int) -> void:
	var member: NetPlayer = Net.players.get(id)
	if member != null:
		_keep(member)
		just_came[TripPlace.who_is(member)] = true
		run.join(TripPlace.who_is(member))
		_send = true


func _physics_process(delta: float) -> void:
	if not Net.is_host() or run == null:
		return
	_since += delta
	_worked += _place.truck.load * delta
	if _since >= _tuning.tick:
		run.advance(_since, _worked / _since, _truck_metres(), _place.people.on_foot())
		_since = 0.0
		_worked = 0.0
	if _send:
		_send = false
		_tell_the_others()


## At the buyer it counts as arrived once it stands: driving past isn't delivering.
func _truck_metres() -> float:
	var metres := _place.way.truck_metres(_place.truck.global_position)
	if _place.truck.velocity.length() > _tuning.delivers_below:
		metres = minf(metres, run.route.buyer().metres - RunTuning.standard().stop_reach - 1.0)
	return metres


func _tell_the_others() -> void:
	if Net.is_alone():
		return
	var data := run.to_data()
	for member: NetPlayer in Net.crew():
		if member.id != Net.my_id():
			Net.tell(member.id, self, &"hear", [data])


## On the others.
func hear(data: Dictionary) -> void:
	if not run.apply_data(data):
		push_error("TripLink: the host sent a run that makes no sense")
