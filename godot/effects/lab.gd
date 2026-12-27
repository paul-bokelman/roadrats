class_name EffectsLab
extends Node3D
## Beer and pills to try and to film: godot --path godot res://effects/lab.tscn (B a beer, 1 to 6 the pills, F a plate of food).
##   tools/film.sh /abs/out.mp4 res://effects/lab.tscn --do=beer [--beers=4] [--since=20] [--where=ground|deck|drive] [--seen=self|friend]
## --do: beer, or a pill's id. --since: seconds ago. --food=5: he eats after so many seconds. --steady: with less wobble of the
## screen. --speech=/abs/16khz_mono.wav: he says this, through the codec and the jitter buffer, as a friend would hear it.
## --costs: what the screen effect takes on the graphics card. --far=1.5: the friend's camera, further off. --watched=bed|road: at the wheel, seen from the bed or from beside the truck.
## The friend's view is a real one: a second copy of him that only gets the states the network would send, and its own Effects.

const KEYS: Dictionary[Key, StringName] = {KEY_1: &"swapped", KEY_2: &"small", KEY_3: &"strange", KEY_4: &"legs",
		KEY_5: &"float", KEY_6: &"places"}
const PACKET := 320
const POSTS: Array[Vector3] = [Vector3(9.0, 0.0, 36.0), Vector3(5.0, 0.0, 22.0), Vector3(10.0, 0.0, 17.0), Vector3(13.0, 0.0, 34.0)]

var run: Run
var effects: Effects
var friend_sees: Effects = null

var _do := _option("do", "")
var _where := _option("where", "ground")
var _seen := _option("seen", "self")
var _post_at := _option("watched", "")
var _far := _option("far", "1.0").to_float()
var _me: Player
var _friend: Player
var _copy: Player = null            ## him, as a friend's machine has him
var _shown: Player = null           ## whom the friend's camera follows
var _wants := PlayerIntent.new()
var _wheel: TruckControls = null
var _time := 0.0
var _post := 0
var _camera := Camera3D.new()
var _watched := Vector3.INF
var _speech := PackedFloat32Array()
var _said := 0
var _track_ := VoiceCodec.Track.new()
var _packets := 0
var _talker: VoiceTalker = null

@onready var track: TestTrack = $Track


static func _option(called: String, otherwise: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called):
			return arg.get_slice("=", 1)
	return otherwise


func _ready() -> void:
	Settings.steady_screen = "--steady" in OS.get_cmdline_user_args()
	($Track/Air as Node).queue_free()
	($Track/Sun as Node).queue_free()
	_me = track.players.me()
	var tuning := RunTuning.standard().duplicate() as RunTuning
	tuning.pills.assign([StringName(_do)] if Content.find(&"pill", StringName(_do)) != null else [&"legs"])
	run = Run.start(RunTestKit.route(), ["0", "1"], 7, tuning)
	_take()
	RunTestKit.wait(run, _option("since", "0").to_float())
	effects = _effects_for(track.players)
	effects.says = func(words: String) -> void: print(words)
	_place_him()
	_bring_a_friend()
	if _do == "places":
		track.players.of_id[2] = _friend
		effects._hear()
	if _seen == "friend" and _where == "drive":
		_look_in()
	elif _seen == "friend":
		_watch()
	if _option("speech", "") != "":
		_speech = _read(_option("speech", ""))
	if "--costs" in OS.get_cmdline_user_args():
		_costs.call_deferred()


func _effects_for(whom: Players) -> Effects:
	var made := Effects.create()
	add_child(made)
	made.setup(run, whom, run._tuning)
	return made


func _take() -> void:
	if _do == "beer":
		for i in _option("beers", "4").to_int():
			run.drink_beer("0")
	elif _do != "":
		run.swallow_pill("0")


func _place_him() -> void:
	track.place(940.0 if _where == "drive" else 20.0, 14.0 if _where == "drive" else 0.0)
	track.load_box(track.trailer)
	match _where:
		"drive":
			track.drive(940.0)
			_wheel = track.truck.script_controls
			track.truck.seats.sit(0, _me)
		"deck":
			track.truck.handbrake_on = true
			track.ride(_me, 0.0, -1.3)
		_:
			track.truck.handbrake_on = true
			_me.put_at(Transform3D(Basis.IDENTITY, POSTS[0]))
			_me.yaw = 0.3
			if _do == "float":              # (beside the cab, to see how high he is)
				_me.put_at(track.truck.global_transform * Transform3D(Basis.IDENTITY, Vector3(-2.6, 0.0, 1.2)))
	if _do != "":
		_me.local.input.script_intent = _wants
	_me.local.view.far = 4000.0


## Somebody ordinary, to compare him with.
func _bring_a_friend() -> void:
	_friend = Player.create(1, 1 if _do == "places" else 2, _do == "places")      # (ours, so that he can be put somewhere)
	add_child(_friend)
	Player.everyone.erase(_friend)
	_friend.put_at(Transform3D(Basis.IDENTITY, Vector3(7.6, 0.0, 27.0)))
	_friend.yaw = PI * 1.1
	_friend.on_floor = true
	if _friend.local != null:
		_friend.local.input.script_intent = PlayerIntent.new()
		_me.local.view.make_current()
	if _where == "deck":
		track.ride(_friend, 0.65, 0.9, 0.4)
	elif _where == "drive" and _do == "places":
		_friend.put_on(track.truck, Transform3D(Basis.IDENTITY, Vector3(0.0, track.truck.deck_height, -1.3)))
	elif _where == "drive":
		track.truck.seats.sit(1, _friend)
	elif _do == "swapped" or _do == "places":                   # (side by side, to see whose mouth moves)
		_friend.put_at(Transform3D(Basis.IDENTITY, POSTS[0] + Vector3(0.4, 0.0, 1.5)))
		_friend.yaw = 1.1
		_me.yaw = 1.5


## In the cab it is him, not a copy: that wouldn't sit down.
func _look_in() -> void:
	(_me.look as PlayerFigure).figure.set_own(false)
	(effects.screen.get_child(0) as CanvasItem).hide()
	_shown = _me
	add_child(_camera)
	_camera.fov = 50.0
	_camera.far = 4000.0
	_camera.make_current()


## The copy, seen from beside it.
func _watch() -> void:
	_copy = Player.create(0, 1, false)
	_shown = _copy
	add_child(_copy)
	Player.everyone.erase(_copy)
	_me.look.hide()
	_me.look = PlayerLook.new()           # (his own stays unseen)
	_me.add_child(_me.look)
	_me.look.setup(_me)
	(effects.screen.get_child(0) as CanvasItem).hide()      # (his sight, not ours)
	var seen := Players.new()
	seen.of_id = {1: _copy, 2: _friend}
	if _do == "places":
		seen.of_id.erase(2)                  # (the first Effects swaps them)
	friend_sees = _effects_for(seen)
	friend_sees.loudness = func(id: int) -> float: return _loud() if id == 1 else 0.0
	friend_sees.voices.place = func(_id: int, mouth: Node3D) -> void: _speak_from(mouth, &"")
	friend_sees.voices.route = func(id: int, bus: StringName) -> void:
		if id == 1:
			_speak_from(null, bus)
	friend_sees._hear()
	add_child(_camera)
	_camera.fov = 50.0
	_camera.far = 4000.0
	_camera.make_current()


# --- What he does ----------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_time += delta
	run.advance(delta, 0.0, 100.0)
	if _option("food", "") != "" and absf(_time - _option("food", "").to_float()) < delta * 0.6:
		run.eat("0")
	if _do != "":
		_act(delta)
	if _copy != null:
		_copy.net_apply(_me.net_state())
	if not _speech.is_empty():
		_say()


func _act(delta: float) -> void:
	match _where:
		"drive":
			track.truck.script_controls = null
			_wants.move = Vector2(_wheel.steer, -_wheel.go)
			_wants.jump_held = false
		"deck":
			_wants.move = Vector2(0.0, -0.45) if fmod(_time, 3.2) > 2.0 else Vector2.ZERO
			var spot := Vector3(0.0, 0.0, 1.2 if fmod(_time, 6.4) > 3.2 else -1.4)
			_turn_to(spot - _me.in_frame().origin, delta)
		_ when _do == "swapped" or _do == "places" or _do == "float":
			pass
		_:
			var to := POSTS[_post] - _me.global_position
			if to.length() < 1.2:
				_post = (_post + 1) % POSTS.size()
			_wants.move = Vector2(0.0, -1.0)
			_turn_to(to, delta)


## As somebody with a mouse would: he looks to where he wants to go.
func _turn_to(way: Vector3, delta: float) -> void:
	var off := wrapf(atan2(-way.x, -way.z) - _me.yaw, -PI, PI)
	_wants.look = Vector2(clampf(-off * 4.0, -2.6, 2.6), (_me.pitch + 0.06) * 3.0) * delta


func _process(delta: float) -> void:
	if _shown == null:
		return
	var at := _shown.shown_transform().origin
	_watched = at if _watched == Vector3.INF else _watched.lerp(at, 1.0 - exp(-5.0 * delta))
	var from := Vector3(-3.6, 1.7, -1.4)
	var up := 0.75
	if _do == "float" and _where == "ground":
		var side := track.truck.shown_transform()
		_camera.look_at_from_position(side * Vector3(-10.5, 1.9, 5.0), Vector3(at.x, maxf(at.y * 0.8, 0.9), at.z).lerp(side.origin + Vector3.UP * 1.2, 0.3))
		return
	if _where == "drive" and _post_at == "bed":      # (as whoever stands in the bed sees him, through the back window)
		var bed := track.truck.shown_transform()
		_camera.fov = 60.0
		_camera.look_at_from_position(bed * Vector3(0.1, track.truck.deck_height + 1.15, -0.7), at + Vector3.UP * 0.95)
		return
	if _where == "drive" and _post_at == "road":     # (from a car beside him, in at his window)
		_camera.fov = 40.0
		_camera.look_at_from_position(at + _me.ride.shown_transform().basis * Vector3(3.6, 1.3, 0.5) * _far, at + Vector3.UP * 0.85)
		return
	if _where == "drive" and _do == "legs":       # (from beside the dashboard, down to his feet)
		var cab := _me.ride.shown_transform().basis
		_friend.hide()
		_camera.fov = 78.0
		_camera.near = 0.03
		_camera.look_at_from_position(at + cab * Vector3(-0.85, 0.8, 0.42), at + cab * Vector3(0.05, 0.3, 0.32))
		return
	if _where == "drive":
		_watched = at
		from = _me.ride.shown_transform().basis * Vector3(3.4, 1.0, 3.2)
	elif _where == "deck":
		from = track.truck.shown_transform().basis * Vector3(0.0, 1.5, -3.6)
	_camera.look_at_from_position(_watched + from * _far, _watched + Vector3.UP * up)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_B:
		run.drink_beer("0")
	elif key.physical_keycode == KEY_F:
		run.eat("0")
	elif KEYS.has(key.physical_keycode):
		run._tuning.pills.assign([KEYS[key.physical_keycode]])
		run.eat("0")
		run.swallow_pill("0")


# --- What he says ------------------------------------------------------------------------------------------------------------------

static func _read(path: String) -> PackedFloat32Array:
	var wave := AudioStreamWAV.load_from_file(path)
	var out := PackedFloat32Array()
	for i in wave.data.size() / 2:
		out.append(wave.data.decode_s16(i * 2) / 32768.0)
	return out


func _say() -> void:
	if _talker == null:
		_speak_from(_copy if _copy != null else _me, EffectVoices.UNDER)
	while _said + PACKET <= _speech.size() and _said < int(_time * 16000.0):
		_talker.hear(VoiceCodec.encode(_track_, _speech.slice(_said, _said + PACKET), _packets), _time)
		_said += PACKET
		_packets += 1


## A new talker for a new bus: VoiceTalker can't change its own yet.
func _speak_from(mouth: Node3D, bus: StringName) -> void:
	var old := _talker
	if bus != &"":
		_talker = VoiceTalker.new().setup(VoiceChat.TUNING, bus)
		add_child(_talker)
		if old != null:
			_talker.jitter = old.jitter
			old.queue_free()
	if _talker != null and mouth != null:
		_talker.speak_from(mouth)


func _loud() -> float:
	if _speech.is_empty():
		return clampf(sin(_time * 21.0) * 0.5 + sin(_time * 7.3) * 0.6 + 0.1, 0.0, 1.0) if fmod(_time, 3.0) < 1.8 else 0.0
	var from := maxi(_said - PACKET * 6, 0)
	return clampf(VoiceCodec.loudness(_speech.slice(from, from + PACKET)) * 6.0, 0.0, 1.0)


# --- What it costs -------------------------------------------------------------------------------------------------------------------

func _costs() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	effects.set_process(false)
	var best: Dictionary[String, float] = {"without": INF, "double": INF, "lids too": INF, "strange too": INF}
	for turn in 6:
		for what: String in best:
			effects.screen.show_strange(1.0 if what == "strange too" else 0.0, 2.0, _time, 1.0)
			effects.screen.show_bends(0.0 if what == "without" else 0.03, 0.05, 0.3 if what.ends_with("too") else 0.0)
			for i in 70:
				await get_tree().process_frame
				if i >= 20:
					best[what] = minf(best[what], RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	for what: String in best:
		print("COST %s: %.2f ms at %s, %s" % [what, best[what], get_viewport().get_texture().get_size(), RenderingServer.get_current_rendering_method()])
	get_tree().quit()
