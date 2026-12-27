extends SmokeTest
## Two or more real copies of the game over ENet: tools/net_smoke.sh. One is the host, the others are clients.
## Checks a refused build, joining late, asking and telling, a synced thing both ways (and client to client),
## changing place together, no joining on the road, voice, and the host leaving.

const GOAL := Vector3(2, 1, -3)

var _role := option("role")
var _port := option("port").to_int()
var _number := option("number").to_int()       ## which client this is
var _clients := option("clients").to_int()
var _events: Array[String] = []
var _level: Node3D


func _ready() -> void:
	Net.place_requested.connect(_on_place_requested)
	Net.place_started.connect(func(place: StringName) -> void: _events.append("started %s" % place))
	Net.session_started.connect(func() -> void: _events.append("in"))
	Net.session_failed.connect(func(reason: String) -> void: _events.append("failed: " + reason))
	Net.session_ended.connect(func(reason: String) -> void: _events.append("ended: " + reason))
	Net.player_refused.connect(func(who: String, reason: String) -> void: _events.append("refused %s: %s" % [who, reason]))
	Net.player_ready.connect(func(id: int) -> void: _events.append("ready %d" % id))
	Net.my_name = "Host" if _role == "host" else "Client%d" % _number
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func _host() -> void:
	Net.host(false, _port)
	check(await until(func() -> bool: return _saw("in")), "hosting")
	Net.go_to(&"stop", {"seed": 5}, true)
	check(_saw("started stop"), "the stop starts at once when alone")
	_thing("Prop").position = Vector3(0, 5, 0)
	check(await until(func() -> bool: return _count("ready ") == _clients, FIRST_WAIT), "clients join late and get ready")
	check(_count("refused ") == _clients, "the other build was refused first, and the host is told")
	var slots := Net.crew().map(func(player: NetPlayer) -> int: return player.slot)
	check(slots == range(_clients + 1), "slots %s" % [slots])
	check(await until(func() -> bool: return _thing("Prop").times_told == _clients), "clients ask, everybody is told")
	await _glide(_thing("Prop"))
	for player: NetPlayer in Net.crew().slice(1):
		check(await until(func() -> bool: return _at_goal(_body(player.id))), "%s's own body arrives here" % player.name)
		check(await until(func() -> bool: return Net.voice.talker(player.id) != null and Net.voice.talker(player.id).played > 5),
			"%s's voice arrives" % player.name)
	await pause(1.0)
	Net.go_to(&"road", {"seed": 6})
	check(not _saw("started road"), "the host waits for the others")
	check(await until(func() -> bool: return _saw("started road")), "and starts when they are ready")
	Net.tell_all(_thing("Prop"), &"open", [1, _thing("Prop")])
	check(await until(func() -> bool: return _count("refused ") == _clients + 1), "nobody joins on the road")
	for player: NetPlayer in Net.crew():
		if player.name == "Client3":
			Net.kick(player.id, "Out you go.")
	await pause(1.0)


func _client() -> void:
	var address := "127.0.0.1:%d" % _port
	Net.build = NetBuild.current()
	var commit := Net.build.commit
	Net.build.commit = "another"
	Net.join(address)
	check(await until(func() -> bool: return _saw("failed: Different versions")), "another build is refused in words")
	check(Net.is_host() and not Net.is_online(), "and we are solo again")
	Net.build.commit = commit
	Net.join(address)
	check(await until(func() -> bool: return _saw("in")), "joined")
	check(await until(func() -> bool: return _saw("started stop")), "taken to the stop")
	check(Net.me().name == "Client%d" % _number and Net.players[Net.HOST].name == "Host", "names")
	var prop := _thing("Prop")
	check(await until(func() -> bool: return not prop.shown.is_empty() and prop.shown[0].y == 5.0), "a thing at rest is where the host has it")
	check(await until(func() -> bool: return Net.players.size() == _clients + 1, FIRST_WAIT), "everybody is listed")
	Net.ask_host(prop, &"ask_open")
	check(await until(func() -> bool: return prop.times_told == _clients), "told what everybody asked for")
	check(prop.opened_by > 1, "told who asked, with a node as argument")
	_talk()
	await _glide(_body(Net.my_id()))
	check(await until(func() -> bool: return _at_goal(prop)), "the host's thing arrives exactly")
	check(prop.shown.size() > 20, "gliding (%d steps shown)" % prop.shown.size())
	for player: NetPlayer in Net.crew():
		if player.id not in [Net.HOST, Net.my_id()]:
			check(await until(func() -> bool: return _at_goal(_body(player.id))), "%s's body arrives through the host" % player.name)
	check(await until(func() -> bool: return _saw("started road")), "on to the road together")
	check(await until(func() -> bool: return _thing("Prop").times_told == 1), "told right after the start")
	if _number == 1:
		Net.leave()
		_events.clear()
		Net.join(address)
		check(await until(func() -> bool: return _saw("failed: They are on the road")), "no joining on the road")
	elif _number == 3:
		check(await until(func() -> bool: return _saw("ended: Out you go.")), "told why when kicked")
	else:
		check(await until(func() -> bool: return _saw("ended: The host left")), "told when the host leaves")


## What App will do: build the place, then say it is ready. Clients are slow here, to prove that the host waits.
func _on_place_requested(place: StringName, _data: Dictionary) -> void:
	if _level != null:
		remove_child(_level)
		_level.queue_free()
	if _role != "host":
		await pause(0.3)
	_level = Node3D.new()
	_level.name = str(place)
	_level.add_child(SmokeThing.make("Prop", Net.HOST))
	add_child(_level)
	Net.place_ready()


func _thing(thing_name: String) -> SmokeThing:
	return _level.get_node(thing_name) as SmokeThing


## A player's own body: every machine makes one for everybody, with the same name.
func _body(id: int) -> SmokeThing:
	var body_name := "Player%d" % id
	if not _level.has_node(body_name):
		_level.add_child(SmokeThing.make(body_name, id))
	return _thing(body_name)


func _glide(thing: SmokeThing) -> void:
	for player: NetPlayer in Net.crew():
		_body(player.id)
	await pause(0.3)
	var from := thing.position
	for i in 60:
		await get_tree().physics_frame
		thing.position = from.lerp(GOAL, (i + 1) / 60.0)


func _talk() -> void:
	var tone := PackedFloat32Array()
	for i in VoiceChat.frame_samples():
		tone.append(sin(i * 0.2) * 0.5)
	for i in 40:
		Net.voice.say(tone)
		await pause(0.02)


func _at_goal(thing: SmokeThing) -> bool:
	return thing.position.is_equal_approx(GOAL)


func _saw(beginning: String) -> bool:
	return _count(beginning) > 0


func _count(beginning: String) -> int:
	return _events.filter(func(event: String) -> bool: return event.begins_with(beginning)).size()


func so_far() -> String:
	return str(_events)
