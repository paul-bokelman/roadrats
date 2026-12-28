class_name SoundLoop
extends RefCounted
## A sound that repeats, as Audio.loop() gives it: say how loud and how high it should be, and it goes there evenly. Silent,
## it costs nothing. It ends when the thing it belongs to is freed, or with end().

var player: Node                          ## AudioStreamPlayer3D under a Node3D, otherwise an AudioStreamPlayer
var level := 0.0                          ## as heard now, 0 to 1 (1: as recorded)
var pitch := 1.0
var lift := 1.0                           ## in the world: AudioTuning.world_lift
var twin: SoundLoop = null                ## the same sound from another place: the two start at the same spot of it, so they stay one sound

var _to := 0.0
var _speed := 0.0                         ## of the level, a second
var _ends := false
var _began := -1                          ## the picture it last started in, and where in the sound
var _began_at := 0.0


func _init(plays: Node) -> void:
	player = plays


func is_alive() -> bool:
	return is_instance_valid(player) and not player.is_queued_for_deletion()


## How loud, and how many seconds it takes to get there. 0: at once.
func to(new_level: float, seconds := 0.0) -> void:
	if seconds > 0.0 and is_equal_approx(new_level, _to) and _speed > 0.0:
		return                                # (on its way there)
	_to = maxf(new_level, 0.0)
	_speed = INF if seconds <= 0.0 else absf(_to - level) / seconds
	if seconds <= 0.0:
		step(0.0)


## In the world: as loud as recorded only up to so many metres, whatever its id says.
func near(metres: float) -> void:
	if player is AudioStreamPlayer3D:
		(player as AudioStreamPlayer3D).unit_size = metres


## In the world: put this much further to the side it is on than other things are (of AudioTuning.panning). For what is
## heard on both sides at once (tyres, rattles): it is what makes them wide.
func spread(times: float) -> void:
	if player is AudioStreamPlayer3D:
		(player as AudioStreamPlayer3D).panning_strength = minf(Audio.TUNING.panning * times, 3.0)


## Fades and is gone.
func end(seconds := 0.2) -> void:
	to(0.0, seconds)
	_ends = true
	if level <= 0.0:
		step(0.0)


## Audio calls it for every picture.
func step(delta: float) -> void:
	if not is_alive():
		return
	level = _to if _speed == INF else move_toward(level, _to, _speed * delta)
	var silent := level < 0.0005
	if silent and _ends:
		player.queue_free()
		return
	player.set(&"volume_linear", level * lift)
	if player is AudioStreamPlayer3D:
		(player as AudioStreamPlayer3D).max_db = linear_to_db(maxf(level * lift, 0.0001))      # (near by it is no louder than this)
	if player.is_inside_tree() and player.get(&"playing") == silent:       # (starts where it stopped: nobody can tell)
		if silent:
			player.call(&"stop")
		else:
			_began_at = randf() * (player.get(&"stream") as AudioStream).get_length()
			if twin != null and twin.is_alive() and twin._began == Engine.get_process_frames():
				_began_at = twin._began_at
			elif twin != null and twin.is_alive() and twin.player.get(&"playing"):
				_began_at = twin.player.call(&"get_playback_position") as float + AudioServer.get_time_since_last_mix()
			_began = Engine.get_process_frames()
			player.call(&"play", _began_at)
	if not silent:
		player.set(&"pitch_scale", maxf(pitch, 0.05))
