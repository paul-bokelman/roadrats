extends SmokeTest
## Two copies over a bad line: tools/net_smoke.sh player. The host does to the client all that a host can do to a player, and
## both check what they see: dressed, small, a ghost and back, put elsewhere without gliding there, floating off.

const WAITS_FOR_A_SLOT := 900.0
const SOON := 1000                  ## milliseconds, with a packet lost on the way

var track: TestTrack
var me: Player
var friend: Player
var wants := PlayerIntent.new()

var _events: Array[String] = []
var _part := ""
var _watches := false               ## he is about to be put elsewhere
var _was := Vector3.INF
var _between := 0                   ## steps in which he was seen on his way


func _ready() -> void:
	Engine.max_fps = 75
	process_physics_priority = 10
	Net.place_requested.connect(_on_place_requested)
	Net.place_started.connect(func(_place: StringName) -> void: _events.append("started"))
	Net.session_started.connect(func() -> void: _events.append("in"))
	Net.session_failed.connect(func(why: String) -> void: _events.append("failed: " + why))
	Net.session_ended.connect(func(_why: String) -> void: _events.append("ended"))
	Net.player_ready.connect(func(_id: int) -> void: _events.append("ready"))
	Net.my_name = option("role")
	if option("role") == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func _on_place_requested(_place: StringName, _data: Dictionary) -> void:
	track = (load("res://truck/track/test_track.tscn") as PackedScene).instantiate() as TestTrack
	track.name = "Track"
	add_child(track)
	if Net.is_host():
		track.place(20.0)
	me = track.players.me()
	me.local.input.script_intent = wants
	Net.place_ready()


func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(func() -> bool: return "in" in _events), "hosting")
	Net.go_to(&"track", {}, true)
	check(await until(func() -> bool: return me != null), "a place")
	me.wear(Outfit.for_slot(3))
	me.set_size(0.5, 0.1)
	check(await until(func() -> bool: return me.size == 0.5), "small before he comes")
	me.become_ghost()
	check(await until(func() -> bool: return "ready" in _events, WAITS_FOR_A_SLOT), "the client is here")
	friend = _other()
	check(await until(func() -> bool: return _part == "seen"), "he saw how I was before he came")
	me.set_size(1.0, 0.1)
	me.come_back(track.truck, Vector3(0.6, track.truck.deck_height + 0.05, -2.4))
	friend.move_to(track.truck, Vector3(-0.6, track.truck.deck_height + 0.05, -1.4))
	await _soon(func() -> bool: return friend.ride == track.truck, "put on the truck")
	track.drive()
	check(await until(func() -> bool: return friend.outfit.packed() == Outfit.for_slot(2).packed()), "in what he chose")
	friend.set_size(0.5)
	await _soon(func() -> bool: return friend.size < 1.0, "he begins to shrink")
	check(await until(func() -> bool: return friend.size == 0.5), "small, here too")
	near_(friend.body_height(), Player.TUNING.height * 0.5, "to whatever hits him")
	friend.set_size(1.0)
	check(await until(func() -> bool: return friend.size == 1.0), "and big again")
	check(friend.ride == track.truck, "still aboard")
	friend.tire(0.5)
	await _soon(func() -> bool: return friend.strength < 0.6 and not friend.spent, "half his strength is gone, as I see it")
	friend.tire(1.0)
	await _soon(func() -> bool: return friend.spent and friend.tired() == 1.0, "he is spent, here too")
	friend.refresh(1.0)
	await _soon(func() -> bool: return not friend.spent and friend.strength > 0.9, "and fresh again")
	friend.become_ghost()
	check(friend.ghost and friend not in Player.everyone, "a ghost at once")
	await pause(3.0)
	check(friend.place().origin.distance_to(track.truck.global_position) < 12.0, "who goes along")
	friend.come_back(track.truck, Vector3(-0.6, track.truck.deck_height + 0.05, -1.4))
	await pause(1.0)
	check(friend.ride == track.truck and friend.look.visible and friend.on_floor, "back on the planks")
	_was = friend.in_frame().origin
	_watches = true
	friend.move_to(track.trailer, Vector3(0.0, track.trailer.deck_height + 0.05, -1.2))
	await _soon(func() -> bool: return friend.ride == track.trailer, "put on the trailer")
	await pause(1.0)
	_watches = false
	check(_between == 0, "without gliding there (%d steps on the way)" % _between)
	friend.lift(1.0, 6.0)
	await _soon(func() -> bool: return friend.floating, "he floats")
	check(await until(func() -> bool: return friend.ride == null, 10.0), "off")
	check(await until(func() -> bool: return friend.down, 15.0), "and comes down hard")
	Net.tell_all(self, &"say", ["over"])
	await pause(1.0)


func _client() -> void:
	await pause(0.5)
	Net.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return "started" in _events), "joined over the bad line")
	friend = _other()
	check(await until(func() -> bool: return friend.ghost and not friend.look.visible), "he was a ghost before I came")
	check(friend.outfit.packed() == Outfit.for_slot(3).packed(), "and dressed like that")
	check(await until(func() -> bool: return friend.size == 0.5, 2.0), "and half as big")
	me.wear(Outfit.for_slot(2))
	Net.ask_host(self, &"ask_go_on")
	check(await until(func() -> bool: return not friend.ghost and friend.look.visible and friend.ride == track.truck), "he has a body again")
	check(await until(func() -> bool: return me.size == 0.5), "I am small")
	check(await until(func() -> bool: return me.spent), "I am spent")
	check(await until(func() -> bool: return not me.spent), "and not")
	check(await until(func() -> bool: return me.ghost), "I am dead")
	check(await until(func() -> bool: return not me.ghost), "I am not")
	check(await until(func() -> bool: return me.floating, 30.0), "I float")
	check(await until(func() -> bool: return _part == "over", 40.0), "over")


## There, to his machine, and back again as seen here: twice the line, and the moment that friends are shown behind.
func _soon(done: Callable, what: String) -> void:
	var from := Time.get_ticks_msec()
	var came := await until(done)
	var took := Time.get_ticks_msec() - from
	print("[measured] host: %s: seen after %d ms" % [what, took])
	check(came and took < SOON, what)


func near_(got: float, wanted: float, what: String) -> void:
	check(absf(got - wanted) < 0.01, "%s: %.2f" % [what, got])


func ask_go_on() -> void:
	_part = "seen"


func say(part: String) -> void:
	_part = part


## He is in the one place or in the other, never between.
func _physics_process(_delta: float) -> void:
	if not _watches or not is_instance_valid(friend):
		return
	var from := friend.global_position.distance_to(track.truck.now * _was)
	var to := friend.global_position.distance_to(track.trailer.now * Vector3(0.0, track.trailer.deck_height, -1.2))
	_between += 1 if minf(from, to) > 0.6 else 0


func _other() -> Player:
	for id: int in track.players.of_id:
		if id != Net.my_id():
			return track.players.of_id[id]
	return null


func so_far() -> String:
	return "%s, part '%s', me %s, the friend %s" % [_events, _part, me.global_position if me != null else Vector3.INF, friend.global_position if friend != null else Vector3.INF]
