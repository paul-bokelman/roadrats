class_name TigerYard
extends Node3D
## Somewhere for the tiger: the truck's test track with the cage on the trailer, under the desert's air, and a run of its own.
## The viewer, the tests and the net test build on it.

const STANDS := 700.0               ## along the track: straight and level

var track: TestTrack
var cage: TigerCage
var tiger: Tiger
var run: Run
var cargo: Cargo
var things := Things.new()
var me: Player
var people: Array[Player] = []      ## besides me, on this machine
var rules: RunTuning
var swiped: Array[Player] = []      ## host: what it did
var killed: Array[Player] = []

var _since := 0.0


## ticks: whether time passes for the rules.
static func make(truck_kind := "flat", from := STANDS) -> TigerYard:
	var yard := TigerYard.new()
	yard.name = "Yard"
	yard.track = (load("res://truck/track/test_track.tscn") as PackedScene).instantiate() as TestTrack
	yard.track.truck_kind = truck_kind
	yard.track.name = "Track"
	for old: String in ["Air", "Sun"]:
		yard.track.get_node(old).free()
	yard.set_meta(&"from", from)
	return yard


func _ready() -> void:
	add_child((load("res://look/desert_air.tscn") as PackedScene).instantiate())
	add_child(track)
	things.name = "Things"
	add_child(things)
	track.place(get_meta(&"from") as float)
	track.box.queue_free()
	me = track.players.me()
	cage = (load("res://tiger/tiger_cage.tscn") as PackedScene).instantiate() as TigerCage
	add_child(cage)
	cage.load_on(track.trailer)
	tiger = Tiger.create(cage)
	add_child(tiger)
	rules = RunTuning.standard().duplicate() as RunTuning
	rules.straps = cage.belts.size()
	var route := RunRoute.new([RunRoute.Place.stop(&"pit_stop", "Start", 0.0), RunRoute.Place.stop(&"buyer", "End", 90000.0)])
	run = Run.start(route, ["0"], 7, rules)
	cargo = Cargo.new()
	cargo.name = "Cargo"
	add_child(cargo)
	cargo.setup(run, rules, cage, tiger, func(at: Vector3) -> float: return 100.0 + track.truck.global_position.distance_to(at))
	cargo.feeds_on(things)
	tiger.knock = func(who: Player, seconds: float, push: Vector3) -> void:
		if who in people:
			who.fall(seconds, push)            # (nobody else plays them)
		else:
			Tiger.strikes(who, seconds, push)
	tiger.hunts = func(who: Player) -> bool: return who not in killed
	if Net.is_host():
		run.changed.connect(_tell)
		run.advance(0.001, 0.0, 100.0)
		tiger.swiped.connect(func(who: Player) -> void: swiped.append(who))
		tiger.killed.connect(func(who: Player) -> void: killed.append(who))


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


## Hungry enough for that mood, and no hungrier until it is said.
func make_hungry(share: float, stays := true) -> void:
	run.tiger.hunger = share
	rules.hunger_per_second = 0.0 if stays else rules.hunger_per_second
	run.advance(0.001, 0.0, 100.0)


func let_out() -> void:
	run.set_latch(false)
	run.open_door()
	run.advance(rules.notices_seconds + 0.1, 0.0, 100.0)


## Host. from, speed: in the world.
func throw_meat(from: Transform3D, speed: Vector3) -> Thing:
	return things.put_out(Cargo.MEAT, from, speed)


## Somebody else on this machine, who does what his intent says.
func person(left: float, front: float, onto: Ride) -> Player:
	var made := Player.create(people.size() + 1, people.size() + 2)
	add_child(made)
	made.local.input.script_intent = PlayerIntent.new()
	track.ride(made, left, front, 0.0, onto)
	people.append(made)
	return made
