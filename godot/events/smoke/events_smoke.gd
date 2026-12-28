extends SmokeTest
## Two copies live through the road events over a bad line: tools/net_smoke.sh events. The herd is on its way and a plank is
## gone before the client arrives, so he comes late to both; he is run over on the road, lifted by the dust devil, and sees
## the planks that the host lets go; then he hangs from the bridge's hand rope, and the host sees his hand on it. Each writes down where the herd and the whirl were, and the host compares.

const WAITS_FOR_A_SLOT := 900.0
const BEFORE := 60.0
const GONE_BEFORE := 42
const GIVES: Array[int] = [20, 30, 50]
const HOLDS_AT := 62               ## the row of planks he stands on, holding the rope
const EVERY := 0.25                 ## seconds between two notes

var stage: EventsStage

var _role := option("role")
var _heard: Array[String] = []
var _part := ""
var _herd: Array[Vector4] = []      ## where its middle was, and when (its own seconds)
var _whirl: Array[Vector4] = []
var _next := 0.0
var _late_by := 0.0
var _broke := 0


func _ready() -> void:
	Net.place_requested.connect(_on_place_requested)
	Net.session_started.connect(func() -> void: _heard.append("started" if _role != "host" else "in"))
	Net.session_ended.connect(func(_why: String) -> void: _heard.append("ended"))
	Net.player_ready.connect(func(_id: int) -> void: _heard.append("ready"))
	Net.my_name = _role
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func so_far() -> String:
	if stage == null:
		return str(_heard)
	var events := stage.events
	return "%s, part %s; herd %.1f s, whirl %.1f s, planks %s; I am at %s, down %s" % [_heard, _part, events.stampede.seconds, events.devil.seconds,
			events.bridge.broken, stage.me.global_position.round() if stage.me != null else Vector3.ZERO, stage.me != null and stage.me.down]


func _on_place_requested(_place: StringName, _data: Dictionary) -> void:
	stage = EventsStage.make(&"stampede", BEFORE)
	add_child(stage)
	stage.truck.handbrake_on = true
	stage.events.bridge.plank_broke.connect(func(_at: Vector3) -> void: _broke += 1)
	Net.place_ready()


func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(func() -> bool: return "in" in _heard), "hosting")
	Net.go_to(&"road", {}, true)
	check(await until(func() -> bool: return stage != null and stage.me != null), "on the road")
	stage.events.bridge.give([GONE_BEFORE])
	stage.ride(stage.me, 0.0, 0.0, stage.truck)
	check(await until(func() -> bool: return "ready" in _heard, WAITS_FOR_A_SLOT), "the client is here")
	var friend := _friend()
	if stage.events.stampede.is_over:
		Net.tell_all(self, &"again")                 # (he had to wait for his turn to start: once more, a little on)
	Net.tell_all(self, &"begin", ["herd"])
	check(await until(func() -> bool: return friend.down, 40.0), "the herd runs him over")
	check(await until(func() -> bool: return stage.events.stampede.is_over, 90.0), "it is gone")
	stage.events.devil.begin()
	Net.tell_all(self, &"begin", ["whirl"])
	check(await until(func() -> bool: return stage.events.devil.is_over, 60.0), "the dust devil has come and gone")
	stage.events.bridge.give(GIVES)
	if is_instance_valid(friend):
		friend.refresh(1.0)                        # (run over and dropped, he has little left in his arms, and he is to hang from a rope)
	Net.tell_all(self, &"begin", ["planks"])
	await _sees_him_hang(friend)
	check(await until(func() -> bool: return FileAccess.file_exists(_file())), "the client wrote down what he saw")
	await pause(0.3)
	_compare(str_to_var(FileAccess.get_file_as_string(_file())) as Dictionary)


func _client() -> void:
	await pause(0.5)
	Net.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return _part == "herd", 60.0), "joined over the bad line")
	var events := stage.events
	check(await until(events.stampede.is_running, 5.0), "the herd is on its way here too")
	_late_by = events.stampede.seconds
	check(events.bridge.broken.has(GONE_BEFORE), "the plank that broke before I came is gone")
	stage.stand(stage.me, 5.0, 0.0)
	check(await until(func() -> bool: return stage.me.down, 40.0), "I am run over")
	check(await until(func() -> bool: return _part == "whirl", 90.0), "the herd is gone")
	check(await until(func() -> bool: return events.devil.seconds > 9.0, 20.0), "the dust devil comes")
	var up := false
	for go in 4:                                 # (it swoops and turns: a man who was missed gets in its way again)
		var at := events.devil.where(events.devil.seconds + 0.6)
		stage.desert.prepare_solid(at)
		at.y = stage.desert.height(at.x, at.z) + 0.05
		stage.me.put_at(Transform3D(Basis.IDENTITY, at))
		up = await until(func() -> bool: return stage.me.global_position.y > at.y + 3.0, 3.0)
		if up or not events.devil.is_running():
			break
	check(up, "up I go")
	check(await until(func() -> bool: return _part == "planks", 60.0), "it is gone")
	check(await until(func() -> bool: return GIVES.all(func(row: int) -> bool: return events.bridge.broken.has(row)), 10.0), "the planks give here too")
	var broke := _broke
	await _hang()
	var file := FileAccess.open(_file() + ".part", FileAccess.WRITE)
	file.store_string(var_to_str({"herd": _herd, "whirl": _whirl, "late": _late_by, "broke": broke}))
	file.close()
	DirAccess.rename_absolute(_file() + ".part", _file())
	check(await until(func() -> bool: return "ended" in _heard, 30.0), "the host has compared")


## The client: he holds the rope beside him, and the planks go.
func _hang() -> void:
	var me := stage.me
	var bridge := stage.events.bridge.global_transform
	var z := BridgePlan.row_z(HOLDS_AT)
	var floor_ := BridgePlan.height(z) + BridgePlan.THICK
	check(await until(func() -> bool: return not me.down, 20.0), "I am on my feet again")      # (the whirl dropped him from 6 m: a fall is a knock-down)
	me.put_at(Transform3D(Basis.IDENTITY, bridge * Vector3(1.2, floor_ + 0.06, z)))
	await pause(0.8)
	var way := (bridge * Vector3(BridgeDeck.ROPE_X, floor_ + 0.75, z) - me.eyes()).normalized()
	me.yaw = atan2(-way.x, -way.z)
	me.pitch = asin(way.y)
	await pause(0.3)
	me.local.input.script_intent.reach_held = true
	var hands := Hands.of(me)
	check(await until(func() -> bool: return hands.rail != null, 3.0), "I have the hand rope")
	check(await until(func() -> bool: return _part == "let go", 30.0), "I hang there until the host has looked")
	check(hands.rail != null and not me.on_floor, "still holding on, nothing under me")
	me.local.input.script_intent.reach_held = false
	check(await until(func() -> bool: return hands.rail == null, 2.0), "and let go")


## The host: he hangs there here too, his hand on the same rope.
func _sees_him_hang(friend: Player) -> void:
	var hands := Hands.of(friend)
	check(await until(func() -> bool: return hands.rail != null and hands.rail.is_in_group(HandRail.GROUP), 30.0), "he holds the hand rope")
	var stood := friend.global_position.y
	stage.events.bridge.give(range(HOLDS_AT - 5, HOLDS_AT + 6))
	await pause(3.0)
	var hung := stood - friend.global_position.y
	check(hands.rail != null and hung > 0.2 and hung < 2.0, "he hangs from it here too: %.2f m lower" % hung)
	var most := 0.0
	for i in 60:
		await get_tree().process_frame
		var at := HandRail.shown(hands.rail) * hands.rail_at
		var figure := HandsMotion.figure_of(friend)
		most = maxf(most, minf(figure.palm(Figure.Hand.LEFT).origin.distance_to(at), figure.palm(Figure.Hand.RIGHT).origin.distance_to(at)))
	print("[measured] the host sees his hand %.3f m from the rope at most" % most)
	check(most < 0.1, "with his hand on it")
	Net.tell_all(self, &"begin", ["let go"])


func begin(part: String) -> void:
	_part = part


## Both: the herd starts anew.
func again() -> void:
	var herd := stage.events.stampede
	herd.is_over = false
	herd.seconds = -1.0
	herd.goes_on(3, 5.0)


func _friend() -> Player:
	for id: int in stage.players.of_id:
		if id != Net.my_id():
			return stage.players.of_id[id]
	return null


func _file() -> String:
	return option("seen").path_join("client.txt")


func _physics_process(delta: float) -> void:
	if stage == null or _part == "":
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	var herd := stage.events.stampede
	var devil := stage.events.devil
	if herd.is_running():
		_herd.append(Vector4(herd.centre.x, herd.centre.y, herd.centre.z, herd.seconds))
	if devil.is_running():
		_whirl.append(Vector4(devil.centre.x, devil.centre.y, devil.centre.z, devil.seconds))


func _compare(theirs: Dictionary) -> void:
	var herd := _off(_herd, theirs["herd"] as Array)
	var whirl := _off(_whirl, theirs["whirl"] as Array)
	print("[measured] the client found the herd %.1f s on; its middle is %.2f m off at worst, the dust devil %.2f m; he heard %d planks" % [theirs["late"], herd, whirl, theirs["broke"]])
	check(theirs["late"] > 0.5, "he came late to the herd and found it as far on")
	check(herd < 3.0, "the same herd in the same place")
	check(whirl < 0.6, "the same dust devil in the same place")
	check(theirs["broke"] == GIVES.size(), "each plank breaks once, and those that were gone don't")


## The most that one was away from the other at the same moment of the event.
func _off(mine: Array[Vector4], other: Array) -> float:
	var most := 0.0 if not other.is_empty() else INF
	for there: Vector4 in other:
		for i in range(1, mine.size()):
			if mine[i - 1].w <= there.w and mine[i].w >= there.w:
				var here := mine[i - 1].lerp(mine[i], inverse_lerp(mine[i - 1].w, mine[i].w, there.w))
				most = maxf(most, Vector2(here.x - there.x, here.z - there.z).length())
	return most
