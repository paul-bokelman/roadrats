class_name SoundLoop
extends RefCounted
## A sound that repeats, as Audio.loop() gives it: say how loud and how high it should be, and it goes there evenly. Silent,
## it costs nothing. It ends when the thing it belongs to is freed, or with end().

var player: Node                          ## AudioStreamPlayer3D under a Node3D, otherwise an AudioStreamPlayer
var level := 0.0                          ## as heard now, 0 to 1 (1: as recorded)
var pitch := 1.0
var lift := 1.0                           ## in the world: AudioTuning.world_lift

var _to := 0.0
var _speed := 0.0                         ## of the level, a second
var _ends := false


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
			player.call(&"play", randf() * (player.get(&"stream") as AudioStream).get_length())
	if not silent:
		player.set(&"pitch_scale", maxf(pitch, 0.05))
