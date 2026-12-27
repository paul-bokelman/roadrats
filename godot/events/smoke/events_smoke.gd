extends SmokeTest
## Two copies live through the road events over a bad line: tools/net_smoke.sh events. The herd is on its way and a plank is
## gone before the client arrives, so he comes late to both; he is run over on the road, lifted by the dust devil, and sees
## the planks that the host lets go. Each writes down where the herd and the whirl were, and the host compares.

const WAITS_FOR_A_SLOT := 900.0
const BEFORE := 60.0
const GONE_BEFORE := 42
const GIVES: Array[int] = [20, 30, 50]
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
	check(await until(func() -> bool: return stage.events.stampede.is_over, 60.0), "it is gone")
	stage.events.devil.begin()
	Net.tell_all(self, &"begin", ["whirl"])
	check(await until(func() -> bool: return stage.events.devil.is_over, 60.0), "the dust devil has come and gone")
	stage.events.bridge.give(GIVES)
	Net.tell_all(self, &"begin", ["planks"])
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
	check(await until(func() -> bool: return _part == "whirl", 60.0), "the herd is gone")
	check(await until(func() -> bool: return events.devil.seconds > 9.0, 20.0), "the dust devil comes")
	var at := events.devil.where(events.devil.seconds + 0.6)
	stage.desert.prepare_solid(at)
	at.y = stage.desert.height(at.x, at.z) + 0.05
	stage.me.put_at(Transform3D(Basis.IDENTITY, at))
	check(await until(func() -> bool: return stage.me.global_position.y > at.y + 3.0, 10.0), "up I go")
	check(await until(func() -> bool: return _part == "planks", 60.0), "it is gone")
	check(await until(func() -> bool: return GIVES.all(func(row: int) -> bool: return events.bridge.broken.has(row)), 10.0), "the planks give here too")
	var file := FileAccess.open(_file() + ".part", FileAccess.WRITE)
	file.store_string(var_to_str({"herd": _herd, "whirl": _whirl, "late": _late_by, "broke": _broke}))
	file.close()
	DirAccess.rename_absolute(_file() + ".part", _file())
	check(await until(func() -> bool: return "ended" in _heard, 30.0), "the host has compared")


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
