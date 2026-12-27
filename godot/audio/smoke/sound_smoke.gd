extends SmokeTest
## Two copies in a real run talk to each other over a bad line: tools/net_smoke.sh sound. Whoever hears a friend near by turns
## his own music and beds down and up again; a friend far off, and one's own voice, change nothing.

const MAKE_WAY: Array[StringName] = [&"Music", &"Bed", &"Ambience"]
const TALKS := 3.0                  ## seconds
const FAR := 22.0                   ## metres: still heard, too far to make way for

var place: TripPlace
var me: Player

var _role := option("role")
var _part := ""
var _answers: Dictionary[String, Dictionary] = {}      ## host: what the client's buses did
var _joined := false
var _lowest: Dictionary[StringName, float] = {}
var _rest: Dictionary[StringName, float] = {}         ## before anybody spoke (on a bad line the voice may come before the word to listen)
var _heard := false                 ## the friend, since _listen()


func _ready() -> void:
	Net.my_name = _role
	Net.voice.muted = true          # (no microphone: the frames are made here)
	Net.player_ready.connect(func(_id: int) -> void: _joined = true)
	App.begin()
	App.game.next_seed = 1
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func so_far() -> String:
	return "part %s, heard %s, lowest %s, now %s" % [_part, _heard, _lowest, _levels()]


func _here() -> bool:
	place = App.game.here as TripPlace
	return place != null and Net.is_place_ready() and place.is_node_ready()


func _process(_delta: float) -> void:
	for id: int in Net.players:
		_heard = _heard or id != Net.my_id() and Net.voice.is_talking(id)
	var now := _levels()
	for bus: StringName in now:
		_lowest[bus] = minf(_lowest.get(bus, INF), now[bus])


func _levels() -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	for bus: StringName in MAKE_WAY:
		out[bus] = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))
	return out


func _talk() -> void:
	var angle := 0.0
	var until_then := Time.get_ticks_msec() + TALKS * 1000.0
	while Time.get_ticks_msec() < until_then:
		var frame := PackedFloat32Array()
		for i in VoiceChat.frame_samples():
			angle += TAU * 180.0 / VoiceChat.TUNING.sample_rate
			frame.append(0.4 * sin(angle))
		Net.voice.say(frame)
		await pause(VoiceChat.TUNING.frame_ms / 1000.0)
	for i in VoiceChat.TUNING.hold_ms / VoiceChat.TUNING.frame_ms + 2:
		var quiet := PackedFloat32Array()
		quiet.resize(VoiceChat.frame_samples())
		Net.voice.say(quiet)


## What this copy's buses do while somebody talks: how far down each went, and how far it still is a while after.
func _listen() -> Dictionary:
	_lowest.clear()
	_heard = false
	await pause(TALKS + 0.5)
	var low := _lowest.duplicate()
	await pause(Audio.TUNING.duck_out + 1.5)
	var after := _levels()
	var down := {}
	var left := {}
	for bus: StringName in MAKE_WAY:
		down[bus] = _rest[bus] - (low[bus] as float)
		left[bus] = _rest[bus] - after[bus]
	return {"heard": _heard, "down": down, "left": left}


func _makes_way(got: Dictionary, who: String) -> void:
	print("[measured] %s: %s" % [who, got])
	check(got["heard"] as bool, "%s hears the friend" % who)
	for bus: StringName in MAKE_WAY:
		check(absf((got["down"][bus] as float) + (Audio.TUNING.ducks[bus] as float)) < 0.3, "%s: %s makes way by %.1f dB" % [who, bus, got["down"][bus]])
		check(absf(got["left"][bus] as float) < 0.3, "%s: %s comes back" % [who, bus])


func _stays(got: Dictionary, who: String) -> void:
	print("[measured] %s: %s" % [who, got])
	for bus: StringName in MAKE_WAY:
		check(absf(got["down"][bus] as float) < 0.3, "%s: %s stays" % [who, bus])


# --- The host ----------------------------------------------------------------------------------------------------------

func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(_here), "hosting")
	me = place.players.me()
	_rest = _levels()
	check(await until(func() -> bool: return _joined, FIRST_WAIT), "the client is here")
	check(place.get_children().any(func(each: Node) -> bool: return each is SoundWiring), "the sounds are joined to the run")
	await pause(4.0)
	_talk()
	_stays(await _listen_both("near"), "the host, talking himself")
	_makes_way(_answers["near"], "the client")
	_tell("you")
	_makes_way(await _listen(), "the host")
	await pause(1.0)
	me.put_at(me.global_transform.translated(Vector3(FAR, 0.5, 0.0)))
	await pause(2.0)
	_talk()
	await _listen_both("far")
	check(_answers["far"]["heard"] as bool, "still heard from far")
	_stays(_answers["far"], "the client, the friend being far")


func _listen_both(part: String) -> Dictionary:
	_tell(part)
	var mine := await _listen()
	check(await until(func() -> bool: return _answers.has(part)), "the client has listened: %s" % part)
	return mine


func _tell(part: String) -> void:
	Net.tell_all(self, &"begin", [part])


func ask_note(part: String, got: Dictionary) -> void:
	_answers[part] = got


# --- The client ----------------------------------------------------------------------------------------------------------

func begin(part: String) -> void:
	_part = part
	if _role == "host":
		return
	if part == "you":
		_talk()
	else:
		Net.ask_host(self, &"ask_note", [part, await _listen()])


func _client() -> void:
	await pause(0.5)
	App.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return Net.is_online() and _here(), FIRST_WAIT), "joined over the bad line")
	me = place.players.me()
	_rest = _levels()
	check(await until(func() -> bool: return _part == "far", 60.0), "both have talked")
	check(await until(func() -> bool: return not Net.is_online(), 60.0), "the host is content")
