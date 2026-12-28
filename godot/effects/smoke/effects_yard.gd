class_name EffectsYard
extends Node3D
## Somewhere to take pills: the truck's test track under the desert's air, and a run of its own that the host keeps going
## and sends to the others. The net test builds on it.

const STANDS := 700.0               ## along the track: straight and level

var track: TestTrack
var run: Run
var me: Player
var rules: RunTuning

var _since := 0.0


static func make() -> EffectsYard:
	var yard := EffectsYard.new()
	yard.name = "Yard"
	yard.track = (load("res://truck/track/test_track.tscn") as PackedScene).instantiate() as TestTrack
	yard.track.truck_kind = "flat"
	yard.track.name = "Track"
	for old: String in ["Air", "Sun"]:
		yard.track.get_node(old).free()
	return yard


func _ready() -> void:
	add_child((load("res://look/desert_air.tscn") as PackedScene).instantiate())
	add_child(track)
	track.place(STANDS)
	track.box.queue_free()
	me = track.players.me()
	rules = RunTuning.standard().duplicate() as RunTuning
	var route := RunRoute.new([RunRoute.Place.stop(&"pit_stop", "Start", 0.0), RunRoute.Place.stop(&"buyer", "End", 90000.0)])
	run = Run.start(route, ["0"], 7, rules)
	if Net.is_host():
		run.changed.connect(_tell)
		run.advance(0.001, 0.0, 100.0)


func _physics_process(delta: float) -> void:
	_since += delta
	if Net.is_host() and _since >= 0.1:
		run.advance(_since, 0.0, 100.0)
		_since = 0.0


func _tell() -> void:
	if not Net.is_alone():
		Net.tell_all(self, &"hear", [run.to_data()])


func hear(data: Dictionary) -> void:
	if not Net.is_host():
		run.apply_data(data)
