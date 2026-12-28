extends SmokeTest
## Two copies ride the same truck and trailer over a bad line: tools/net_smoke.sh truck. Each writes down what it had where
## and when (both run on this computer, so they share a clock), and the host compares at the end. In this order: the host's
## script drives while the client walks about on the trailer and crosses to the truck and back; the client stands still on
## the trailer; he jumps off at speed; the truck folds up the trailer in reverse with both on it; the engine is off and
## the client pushes; he takes the wheel and drives while the host rides on the trailer; the host undoes the hitch at speed; the client gets out while it rolls.

const STARTS := 960.0               ## on the track: the hill, the bumps and the tight corner are ahead
const WALKS := 66.0                 ## seconds: past all that, and fast on the straight again
const DRIVES := 14.0
const BUILDING := preload("res://kit/stops/diner_box.tscn")
const BUILT := 520.0                ## metres on from where the client sets off: he gets there after his part is over
const FOLDS := 7.0
const WAITS_FOR_A_SLOT := 900.0     ## seconds: only four copies of Godot run at once on this Mac, for everybody
enum { TIME, MY_RIDE, MY_PLACE, HIS_RIDE, HIS_PLACE, TRUCK, TRUCK_SPEED, HE_IS_AT, BOX, BOX_RIDE, MY_YAW, HIS_YAW, HE_IS_DOWN, TRAILER, TRAILER_SPEED, HITCH }
## Where the client walks to: (on the trailer?, left, front).
const WAYS: Array[Array] = [[2, 0.7, -0.2], [2, -0.7, -0.2], [2, -0.7, 1.2], [2, 0.0, 1.6], [1, 0.0, -3.0], [1, 0.6, -1.4], [1, -0.6, -1.4], [1, 0.0, -3.0], [2, 0.0, 1.6]]

var track: TestTrack
var me: Player
var friend: Player
var _building: Node3D
var wants := PlayerIntent.new()

var _role := option("role")
var _events: Array[String] = []
var _seen := {"walk": [], "idle": [], "off": [], "fold": [], "push": [], "drive": [], "undone": [], "out": []}     ## of each part: rows as in the enum above
var _part := ""
var _corner := 0
var _crossed := 0
var _since := 0.0                   ## seconds since he jumped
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
		track.place(STARTS)
		track.load_box(track.trailer, 0.0, -1.2)       # (out of his way)
	me = track.players.me()
	track.truck.crashed.connect(func(speed: float) -> void: _events.append("crashed %.0f" % speed))
	track.truck.horn.connect(func(on: bool) -> void: _events.append("horn %s" % on))
	me.local.input.script_intent = wants
	Net.place_ready()


func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(func() -> bool: return "in" in _events), "hosting")
	Net.go_to(&"track", {}, true)
	check(await until(func() -> bool: return "ready" in _events, WAITS_FOR_A_SLOT), "the client is here")
	friend = _other()
	await pause(1.5)
	track.drive(STARTS)
	_tell("walk")
	check(await until(func() -> bool: return friend.ride == track.trailer, 5.0), "a friend rides on the trailer here too")
	await pause(WALKS)
	check(friend.ride != null, "and never fell off")
	_tell("idle")
	await pause(maxf(option("idle").to_float(), 10.0))
	check(friend.ride == track.trailer, "he stands on the trailer")
	_tell("off")
	check(await until(func() -> bool: return friend.ride == null), "he jumps off")
	check(await until(func() -> bool: return is_instance_valid(friend) and friend.down), "and tumbles, here too")
	await pause(3.0)
	await _stop()
	_tell("fold")
	track.ride(me, 0.6, -2.4)
	check(await until(func() -> bool: return friend.ride == track.trailer, 5.0), "he is on it again")
	var does := TruckControls.new()
	track.truck.script_controls = does
	track.truck.handbrake_on = false
	does.go = -0.6
	does.steer = 0.25
	await pause(FOLDS)
	check(_fold() > 40.0 and friend.ride == track.trailer, "backwards it folds up: %.0f degrees" % _fold())
	does.go = 0.5
	does.steer = 0.0
	await pause(6.0)
	track.truck.script_controls = null
	track.truck.handbrake_on = true
	check(await until(func() -> bool: return track.truck.velocity.length() < 0.2), "forwards it straightens, and stops")
	track.truck.set_engine(false)
	track.truck.handbrake_on = false
	_tell("push")
	check(await until(func() -> bool: return track.truck.forward_speed() > 0.6, 15.0), "the engine is off, and the client pushes the rig")
	_say("push: one alone gets it to %.2f m/s" % track.truck.forward_speed())
	track.truck.set_engine(true)
	check(await until(func() -> bool: return track.truck.velocity.length() < 0.2), "with the engine on again it stops")
	track.truck.handbrake_on = true
	track.ride(me, 0.6, 0.4, PI, track.trailer)
	track.load_box(track.trailer, 0.0, -1.2)
	Net.tell_all(self, &"build", [_along() + BUILT])
	_tell("drive")
	check(await until(func() -> bool: return track.truck.seats.driver() == friend), "the client takes the wheel")
	check(not track.truck.synced.is_mine() and not track.trailer.synced.is_mine(), "and the truck is his, with the trailer")
	check(await until(func() -> bool: return track.truck.forward_speed() > 5.0, 10.0), "it drives off")
	check(await until(func() -> bool: return track.truck.load > 0.2, 5.0), "the host hears how hard the engine works")
	check(await until(func() -> bool: return "horn true" in _events and "horn false" in _events, 5.0), "and the client's horn, and its end")
	await pause(DRIVES)
	check(me.ride == track.trailer, "the host still rides on the trailer")
	_tell("undone")
	await pause(0.5)
	track.trailer.coupling.use(me)
	check(await until(func() -> bool: return track.trailer.synced.is_mine()), "the host undoes the hitch: the trailer is his again")
	await pause(3.0)
	check(me.ride == track.trailer and not track.trailer.is_tipped(), "and rolls on by itself")
	_tell("out")
	check(not _has_crashed(), "nobody has run into anything yet")
	check(await until(_has_crashed, 25.0), "he runs into a building, and the host hears of it")
	check(await until(func() -> bool: return track.truck.synced.is_mine()), "the client gets out: the truck is the host's again")
	await pause(2.5)
	var left := track.truck.global_position.distance_to(_building.global_position)
	_say("a building: %s, the truck stands %.1f m from its middle" % [_events, left])
	check(left < 15.0 and track.truck.velocity.length() < 1.0, "it stopped him, also when he gets out at once")
	check(_events.filter(func(what: String) -> bool: return what.begins_with("crashed")).size() == 1, "one crash, not one from each machine")
	_tell("")
	check(await until(func() -> bool: return FileAccess.file_exists(_file("client"))), "the client wrote down what he saw")
	await pause(0.3)
	_save()
	_compare(str_to_var(FileAccess.get_file_as_string(_file("client"))) as Dictionary)


func _stop() -> void:
	track.driver.stop_at = 0.0
	check(await until(func() -> bool: return absf(track.truck.forward_speed()) < 0.3, 15.0), "the truck stops")
	track.driver.let_go()
	track.truck.handbrake_on = true


func _fold() -> float:
	return rad_to_deg(track.truck.global_basis.z.angle_to(track.trailer.global_basis.z))


func _client() -> void:
	await pause(0.5)
	Net.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return "started" in _events), "joined over the bad line")
	friend = _other()
	check(await until(func() -> bool: return _part == "walk"), "off we go")
	track.ride(me, 0.6, 0.0, PI, track.trailer)
	while _part == "walk":
		_wander()
		await get_tree().physics_frame
	_say("crossed the hitch %d times" % _crossed)
	check(_crossed >= 4, "he went over the hitch and back")
	wants.jump = false
	wants.move = Vector2.ZERO
	track.ride(me, 0.7, -0.2, PI, track.trailer)
	check(await until(func() -> bool: return _part == "off", 400.0), "stood there")
	me.yaw = PI * 1.5                    # (over the rail)
	wants.move = Vector2(0, -1)
	wants.run = true
	wants.jump = true
	check(await until(func() -> bool: return me.ride == null, 4.0), "off at speed")
	check(await until(func() -> bool: return me.down and _part == "off", 4.0), "down")
	wants.move = Vector2.ZERO
	wants.run = false
	check(await until(func() -> bool: return _part == "fold", 30.0), "it stopped for me")
	track.ride(me, -0.6, 0.0, PI, track.trailer)
	check(await until(func() -> bool: return _part == "push", 30.0), "the engine is off")
	me.put_at(track.trailer.now * Transform3D(Basis.IDENTITY, Vector3(0.6, 0.1, -2.6)))
	me.yaw = track.trailer.global_rotation.y + PI
	wants.move = Vector2(0, -1)
	check(await until(func() -> bool: return _part == "drive", 40.0), "my turn")
	wants.move = Vector2.ZERO
	me.put_at(track.truck.now * Transform3D(Basis.IDENTITY, Vector3(1.9, 0.3, 1.7)))
	me.yaw = track.truck.global_rotation.y + PI * 0.5
	await pause(0.8)
	wants.use = true
	check(await until(func() -> bool: return me.seat != null), "at the wheel")
	check(await until(func() -> bool: return track.truck.synced.is_mine()), "the truck is mine")
	track.drive(_along())
	track.truck.script_controls.horn = true
	await pause(0.4)
	track.truck.script_controls.horn = false
	check(await until(func() -> bool: return _part == "out", 60.0), "time to get out")
	check(await until(func() -> bool: return track.truck.velocity.length() < 3.0, 25.0), "into the building")
	_say("the client stands %.1f m from the building's middle, off the rig: %s" % [track.truck.global_position.distance_to(_building.global_position), _off()])
	track.driver.let_go()
	wants.use = true
	check(await until(func() -> bool: return me.seat == null), "out")
	check(await until(func() -> bool: return _part == ""), "done")
	_seen["parts_off"] = _off()
	_save()
	check(await until(func() -> bool: return "ended" in _events, 30.0), "the host has compared")


## On both machines, before the client takes the wheel: a building of the game across the road.
func build(along: float) -> void:
	_building = BUILDING.instantiate() as Node3D
	track.add_child(_building)
	_building.global_transform = track.road.spot(along)


func _has_crashed() -> bool:
	return _events.any(func(what: String) -> bool: return what.begins_with("crashed"))


## From place to place on the trailer, over to the truck and back again.
func _wander() -> void:
	_since += 1.0 / 120.0
	var goal := WAYS[_corner]
	var there := Ride.numbered(goal[0] as int)
	var to := me.frame().affine_inverse() * (there.now * Vector3(goal[1] as float, there.deck_height, goal[2] as float)) - me.in_frame().origin
	if me.ride == there and Vector2(to.x, to.z).length() < 0.2:
		_corner = (_corner + 1) % WAYS.size()
		_crossed += 1 if WAYS[_corner][0] != goal[0] else 0
	me.yaw = lerp_angle(me.yaw, atan2(-to.x, -to.z), 0.12)
	wants.move = Vector2(0, -1)
	var low := me.in_frame().origin.y < me.ride.deck_height - 0.2 if me.ride != null else false      # (on the drawbar)
	if low and _since > 0.45:
		_since = 0.0
		wants.jump = true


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

## (his place as he is seen to be: up a step he follows his body, Player.lag)
func _physics_process(_delta: float) -> void:
	if _part == "" or friend == null:
		return
	var hitch := (track.truck.now * track.truck.hitch.position).distance_to(track.trailer.now * track.trailer.eye.position) if track.trailer.truck != null else 0.0
	(_seen[_part] as Array).append([Net.sync.clock() + _clock_off, _number(me.ride), me.net_state()[1], _number(friend.ride), friend.in_frame().origin,
			track.truck.now, track.truck.velocity, friend.global_position, track.box.in_frame(), _number(track.box.ride), me.yaw, friend.yaw, friend.down,
			track.trailer.now, track.trailer.velocity, hitch])


static func _number(ride: Ride) -> int:
	return ride.number if ride != null else 0


func _process(delta: float) -> void:
	if _part == "" or friend == null:
		return
	_longest_picture = maxf(_longest_picture, delta)
	_count_packets(track.truck.synced.past if not track.truck.synced.is_mine() else friend_states())
	_frames.append([_part, delta, track.truck.shown_transform(), friend.shown_transform().origin, track.truck.velocity, track.trailer.shown_transform(), track.trailer.velocity])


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


## What has come off the rig, as this machine has it.
func _off() -> Array:
	return (track.truck.parts.off() + track.trailer.parts.off()).map(func(id: StringName) -> String: return String(id))


func _compare(theirs: Dictionary) -> void:
	_say("off the rig after the crash: %s here, %s on the client" % [_off(), theirs["parts_off"]])
	check(_off() == theirs["parts_off"], "both have the same parts off")
	for part: String in ["walk", "fold"]:
		var walk := _errors(theirs[part], _seen[part])
		if part == "walk":
			_say("walk: the worst moments (m apart, seconds to the nearest change of ride): %s" % [_worst(theirs[part], _seen[part], walk[0])])
		_say("%s: the friend, %.0f ms behind his own machine: %.1f cm off on average, %.1f cm in 95 of 100 steps, %.1f cm at worst" % [part, walk[0] * 1000.0, walk[1], walk[2], walk[3]])
		check(walk[2] < 5.0, "%s: a friend is where he was a moment ago" % part)
	var idle: Array = (_seen["idle"] as Array).slice(240, -60)
	var worst := 0.0
	for row: Array in idle:
		worst = maxf(worst, (row[HIS_PLACE] as Vector3).distance_to(idle[0][HIS_PLACE] as Vector3))
	_say("idle: standing on the trailer for %.0f s he drifts %.2f cm at most" % [idle.size() / 120.0, worst * 100.0])
	check(worst < 0.01, "an idle friend doesn't drift")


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
			if own[i][0] > when or own[i][MY_RIDE] != step[HIS_RIDE] or own[i + 1][MY_RIDE] != step[HIS_RIDE]:
				continue
			var part := clampf((when - own[i][0]) / maxf(own[i + 1][0] - own[i][0], 0.0001), 0.0, 1.0)
			off.append((own[i][MY_PLACE] as Vector3).lerp(own[i + 1][MY_PLACE], part).distance_to(step[HIS_PLACE]) * 100.0)
			sum += off[-1]
		off.sort()
		if off.size() > 100 and sum / off.size() < best[1]:
			best = [late / 1000.0, sum / off.size(), off[int(off.size() * 0.95)], off[-1]]
	return best


## The five worst moments that lie apart, to see what they have in common.
func _worst(own: Array, seen: Array, late: float) -> Array[String]:
	var found: Array[Array] = []
	var changes := PackedFloat64Array()
	for i in range(1, own.size()):
		if own[i][MY_RIDE] != own[i - 1][MY_RIDE]:
			changes.append(own[i][TIME] as float)
	var i := 0
	for step: Array in seen.slice(240, -120):
		var when: float = step[TIME] - late
		while i < own.size() - 1 and own[i][TIME] < when:
			i += 1
		if own[i][MY_RIDE] == step[HIS_RIDE]:
			found.append([(own[i][MY_PLACE] as Vector3).distance_to(step[HIS_PLACE]), when, own[i][MY_PLACE], step[HIS_PLACE]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out: Array[String] = []
	var times := PackedFloat64Array()
	for one: Array in found:
		var apart := true
		for time: float in times:
			apart = apart and absf(time - (one[1] as float)) > 0.5
		if apart and out.size() < 5:
			times.append(one[1] as float)
			var near := INF
			for change: float in changes:
				near = minf(near, absf(change - (one[1] as float)))
			out.append("%.3f/%.2f" % [one[0], near])
	return out


## How the truck and the friend moved in this copy's pictures, from one to the next.
func _smoothness() -> void:
	_gaps.sort()
	var long := 0
	for gap: float in _gaps:
		long += 1 if gap > 0.13 else 0
	_say("%d states arrived; %d times more than two were missing in a row, the longest gap %.0f ms; the longest picture took %.0f ms" % [_gaps.size(), long, _gaps[-1] * 1000.0, _longest_picture * 1000.0])
	for part: String in _seen:
		if part == "parts_off":               # (names, not rows)
			continue
		var truck_off := 0.0
		var trailer_off := 0.0
		var hitch := 0.0
		var jump := 0.0
		var changes := 0
		var before: Array = []
		for step: Array in _seen[part]:
			if not before.is_empty():
				truck_off = maxf(truck_off, _uneven(before, step, TRUCK, TRUCK_SPEED))
				trailer_off = maxf(trailer_off, _uneven(before, step, TRAILER, TRAILER_SPEED))
				hitch = maxf(hitch, step[HITCH] as float)
				var moved := (step[HE_IS_AT] as Vector3) - (before[HE_IS_AT] as Vector3)
				if step[HIS_RIDE] != before[HIS_RIDE] and moved.length() < 30.0:       # (further: he was put there)
					changes += 1
					jump = maxf(jump, moved.distance_to((step[TRUCK_SPEED] as Vector3) / 120.0))
			before = step
		_say("%s: in a step the truck is never more than %.1f cm off its speed, the trailer %.1f; the hitch gives %.1f cm; the friend changes frame %d times, jumping %.1f cm at most" % [part, truck_off * 100.0, trailer_off * 100.0, hitch * 100.0, changes, jump * 100.0])
	var worst := 0.0
	var rough := PackedFloat64Array()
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


static func _uneven(before: Array, step: Array, what: int, speed: int) -> float:
	var moved := (step[what] as Transform3D).origin - (before[what] as Transform3D).origin
	return moved.distance_to((step[speed] as Vector3) / 120.0) if moved.length() < 5.0 else 0.0


func so_far() -> String:
	if track == null:
		return "%s, part '%s'" % [_events, _part]
	return "%s, corner %d, part '%s', the truck at %s, I'm at %s seen from it, looking at %s" % [_events, _corner, _part, track.truck.now, track.truck.now.affine_inverse() * me.global_position, me.local.reach.hit]
