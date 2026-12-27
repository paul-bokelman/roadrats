extends SmokeTest
## Two copies ride the same truck over a bad line: tools/net_smoke.sh truck. Each writes down what it had where and when
## (both run on this computer, so they share a clock), and the host compares at the end. In this order: the host's script
## drives while the client walks about on the deck; the client jumps off at speed; the client takes the wheel and drives
## while the host rides; the client gets out while it rolls.

const STARTS := 960.0               ## on the track: the hill, the bumps and the tight corner are ahead
const WALKS := 66.0                 ## seconds: past all that, and fast on the straight again
const DRIVES := 14.0

var track: TestTrack
var me: Player
var friend: Player
var wants := PlayerIntent.new()

var _role := option("role")
var _events: Array[String] = []
var _seen := {"walk": [], "off": [], "drive": [], "out": []}     ## of each part: [time, my deck place, friend's deck place, truck's transform, box, ...]
var _part := ""
var _corner := 0
var _clock_off := 0.0               ## from the network's even clock to the time of day
var _frames: Array = []
var _longest_picture := 0.0
var _newest := 0.0
var _gaps := PackedFloat32Array()   ## between two states that arrived, as they were sent


func _ready() -> void:
	Engine.max_fps = 75                 # (not a neat part of 120 steps: like a real screen)
	Net.place_requested.connect(_on_place_requested)
	Net.place_started.connect(func(_place: StringName) -> void: _events.append("started"))
	Net.session_started.connect(func() -> void: _events.append("in"))
	Net.session_failed.connect(func(why: String) -> void: _events.append("failed: " + why))
	Net.session_ended.connect(func(_why: String) -> void: _events.append("ended"))
	Net.player_ready.connect(func(_id: int) -> void: _events.append("ready"))
	Net.my_name = _role
	process_physics_priority = 10       # (after everything has moved)
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func _on_place_requested(_place: StringName, _data: Dictionary) -> void:
	track = (load("res://truck/track/test_track.tscn") as PackedScene).instantiate() as TestTrack
	track.name = "Track"
	add_child(track)
	if Net.is_host():
		track.truck.put_at(track.road.spot(STARTS, 0.02))
	me = track.players.me()
	me.local.input.script_intent = wants
	Net.place_ready()


func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(func() -> bool: return "in" in _events), "hosting")
	Net.go_to(&"track", {}, true)
	check(await until(func() -> bool: return "ready" in _events, FIRST_WAIT), "the client is here")
	friend = _other()
	await pause(1.5)
	track.drive(STARTS)
	_tell("walk")
	check(await until(func() -> bool: return friend.truck == track.truck, 5.0), "a friend rides on the deck here too")
	await pause(WALKS)
	check(friend.truck == track.truck, "and never fell off")
	_tell("off")
	check(await until(func() -> bool: return friend.truck == null), "he jumps off")
	check(await until(func() -> bool: return is_instance_valid(friend) and friend.down), "and tumbles, here too")
	await pause(3.0)
	track.driver.stop_at = 0.0
	check(await until(func() -> bool: return absf(track.truck.forward_speed()) < 0.3, 15.0), "the truck stops")
	track.driver.let_go()
	track.truck.handbrake_on = true
	track.ride(me, 0.6, -2.4)
	track.box.put_on(track.truck, Transform3D(Basis.IDENTITY, Vector3(-0.4, track.truck.deck_height + 0.01, -0.4)))
	_tell("drive")
	check(await until(func() -> bool: return track.truck.seats.driver() == friend), "the client takes the wheel")
	check(not track.truck.synced.is_mine(), "and the truck is his")
	check(await until(func() -> bool: return track.truck.forward_speed() > 5.0, 10.0), "it drives off")
	await pause(DRIVES)
	check(me.truck == track.truck, "the host still rides on it")
	_tell("out")
	check(await until(func() -> bool: return track.truck.synced.is_mine()), "the client gets out: the truck is the host's again")
	await pause(2.5)
	_tell("")
	check(await until(func() -> bool: return FileAccess.file_exists(_file("client"))), "the client wrote down what he saw")
	await pause(0.3)
	_save()
	_compare(str_to_var(FileAccess.get_file_as_string(_file("client"))) as Dictionary)


func _client() -> void:
	await pause(0.5)
	Net.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return "started" in _events), "joined over the bad line")
	friend = _other()
	check(await until(func() -> bool: return _part == "walk"), "off we go")
	track.ride(me, 0.6, -2.4)
	while _part == "walk":
		_wander()
		await get_tree().physics_frame
	wants.move = Vector2(0, -1)
	wants.run = true
	me.yaw = 0.0                         # (off the open end)
	wants.jump = true
	check(await until(func() -> bool: return me.truck == null, 4.0), "off at speed")
	check(await until(func() -> bool: return me.down and _part == "off", 4.0), "down")
	wants.move = Vector2.ZERO
	wants.run = false
	check(await until(func() -> bool: return _part == "drive", 30.0), "my turn")
	me.put_at(track.truck.now * Transform3D(Basis.IDENTITY, Vector3(1.9, 0.3, 1.25)))
	me.yaw = track.truck.global_rotation.y + PI * 0.5
	await pause(0.8)
	wants.use = true
	check(await until(func() -> bool: return me.seat != null), "at the wheel")
	check(await until(func() -> bool: return track.truck.synced.is_mine()), "the truck is mine")
	track.drive(_along())
	check(await until(func() -> bool: return _part == "out", 60.0), "time to get out")
	track.driver.let_go()
	wants.use = true
	check(await until(func() -> bool: return me.seat == null), "out")
	check(await until(func() -> bool: return _part == ""), "done")
	_save()
	check(await until(func() -> bool: return "ended" in _events, 30.0), "the host has compared")


## About the deck, round and round, never near the box or the end.
func _wander() -> void:
	var at := me.in_frame().origin
	var corners: Array[Vector2] = [Vector2(0.7, -2.7), Vector2(-0.7, -2.7), Vector2(-0.7, -1.4), Vector2(0.7, -1.4)]
	var to := corners[_corner] - Vector2(at.x, at.z)
	if to.length() < 0.15:
		_corner = (_corner + 1) % corners.size()
	me.yaw = lerp_angle(me.yaw, atan2(-to.x, -to.y), 0.12)
	wants.move = Vector2(0, -1)




func _along() -> float:
	var best := 0
	for i in track.road.points.size():
		if track.road.points[i].distance_squared_to(track.truck.global_position) < track.road.points[best].distance_squared_to(track.truck.global_position):
			best = i
	return best


func _other() -> Player:
	for id: int in track.players.of_id:
		if id != Net.my_id():
			return track.players.of_id[id]
	return null


func _tell(part: String) -> void:
	Net.tell_all(self, &"begin", [part])


func begin(part: String) -> void:
	_part = part
	_clock_off = Time.get_unix_time_from_system() - Time.get_ticks_usec() / 1000000.0


# --- Writing down ------------------------------------------------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if _part == "" or friend == null:
		return
	(_seen[_part] as Array).append([Net.sync.clock() + _clock_off, me.in_frame().origin, me.truck != null, friend.in_frame().origin, friend.truck != null,
			track.truck.now, track.truck.velocity, friend.global_position, track.box.in_frame(), me.yaw, friend.yaw, track.box.truck != null, friend.down])


func _process(delta: float) -> void:
	if _part == "" or friend == null:
		return
	_longest_picture = maxf(_longest_picture, delta)
	_count_packets(track.truck.synced.past if not track.truck.synced.is_mine() else friend_states())
	_frames.append([_part, delta, track.truck.shown_transform(), friend.shown_transform().origin, track.truck.velocity])


func friend_states() -> StateBuffer:
	for child: Node in friend.get_children():
		if child is Synced:
			return (child as Synced).past
	return null


func _count_packets(past: StateBuffer) -> void:
	for time: float in past._times:
		if time > _newest:
			if _newest > 0.0 and time - _newest < 5.0:
				_gaps.append(time - _newest)
			_newest = time


func _file(who: String) -> String:
	return option("seen").path_join(who + ".txt")


func _save() -> void:
	var file := FileAccess.open(_file(_role) + ".part", FileAccess.WRITE)
	file.store_string(var_to_str(_seen))
	file.close()
	DirAccess.rename_absolute(_file(_role) + ".part", _file(_role))
	_smoothness()


# --- Comparing ------------------------------------------------------------------------------------------------------------------------

func _say(what: String) -> void:
	print("[measured] %s: %s" % [_role, what])


func _compare(theirs: Dictionary) -> void:
	var walk := _errors(theirs["walk"], _seen["walk"])
	_say("the walking friend, %.0f ms behind his own machine: %.1f cm off on average, %.1f cm in 95 of 100 steps, %.1f cm at worst" % [walk[0] * 1000.0, walk[1], walk[2], walk[3]])
	check(walk[2] < 5.0, "a friend on the deck is where he was a moment ago")


## [how far behind (s), average, 95%, worst (cm)]: what he did on his machine against what was seen of him here.
func _errors(own: Array, seen: Array) -> Array[float]:
	var best: Array[float] = [0.0, INF, INF, INF]
	for late in range(50, 500, 4):
		var off := PackedFloat32Array()
		var i := 0
		var sum := 0.0
		for step: Array in seen.slice(240, -120):
			var when: float = step[0] - late / 1000.0
			while i < own.size() - 2 and own[i + 1][0] < when:
				i += 1
			if own[i][0] > when or not own[i][2]:
				continue
			var part := clampf((when - own[i][0]) / maxf(own[i + 1][0] - own[i][0], 0.0001), 0.0, 1.0)
			off.append((own[i][1] as Vector3).lerp(own[i + 1][1], part).distance_to(step[3]) * 100.0)
			sum += off[-1]
		off.sort()
		if off.size() > 100 and sum / off.size() < best[1]:
			best = [late / 1000.0, sum / off.size(), off[int(off.size() * 0.95)], off[-1]]
	return best


## How the truck and the friend moved in this copy's pictures, from one to the next.
func _smoothness() -> void:
	_gaps.sort()
	var long := 0
	for gap: float in _gaps:
		long += 1 if gap > 0.13 else 0
	_say("%d states arrived; %d times more than two were missing in a row, the longest gap %.0f ms; the longest picture took %.0f ms" % [_gaps.size(), long, _gaps[-1] * 1000.0, _longest_picture * 1000.0])
	for part: String in _seen:
		var most_truck := 0.0
		var most_friend := 0.0
		var before: Array = []
		for step: Array in _seen[part]:
			if not before.is_empty():
				var time := 1.0 / 120.0
				var moved := (step[5] as Transform3D).origin - (before[5] as Transform3D).origin
				most_truck = maxf(most_truck, moved.distance_to((step[6] as Vector3) * time))
				if step[4] and before[4]:
					most_friend = maxf(most_friend, (step[3] as Vector3).distance_to(before[3]))
				elif step[4] != before[4] and (step[7] as Vector3).distance_to(before[7]) < 30.0:     # (further: he was put there)
					var with := (step[6] as Vector3) * time
					_say("%s: the friend changes frame at %.1f m/s, jumping %.2f m" % [part, (step[6] as Vector3).length(), ((step[7] as Vector3) - (before[7] as Vector3)).distance_to(with)])
			before = step
		_say("%s: the truck is never more than %.1f cm a step from its speed; the friend on it moves %.1f cm a step at most" % [part, most_truck * 100.0, most_friend * 100.0])
	var worst := 0.0
	var rough := PackedFloat32Array()
	for i in range(1, _frames.size()):
		var one: Array = _frames[i]
		var was: Array = _frames[i - 1]
		if one[0] == was[0] and one[0] == "walk":
			var moved := (one[2] as Transform3D).origin - (was[2] as Transform3D).origin
			rough.append(absf(moved.length() - (one[4] as Vector3).length() * (one[1] as float)) * 100.0)
			worst = maxf(worst, rough[-1])
	rough.sort()
	if rough.size() > 0:
		_say("walk: from picture to picture the truck is %.1f cm off an even pace in half of them, %.1f in 95 of 100, %.1f at worst (%d pictures)" % [rough[rough.size() / 2], rough[int(rough.size() * 0.95)], worst, rough.size()])


func so_far() -> String:
	return "%s, part '%s'" % [_events, _part]
