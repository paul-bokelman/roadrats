class_name PuppetPlayer
extends RefCounted
## A friend's player on this machine: follows the states his own machine sends (SyncHub already makes them glide). No
## controls and no decisions; it only hears in them that he jumped, landed or fell.

var news: Array = []                ## Player.net_state(), as of this step

var _player: Player
var _fell := 0.0                    ## how fast he came down, at most


func _init(player: Player) -> void:
	_player = player


func step() -> void:
	if news.is_empty():
		return
	var flags := news[4] as int
	_player.floating = flags & Player.Flag.FLOATING != 0
	if news.size() > 8:
		_player.has_been_put(news[8] as int)
		if _player.size != (news[6] as float):
			_player.resize(news[6] as float)
		_player.hear_strength(news[7] as float, flags & Player.Flag.SPENT != 0)
	_player.velocity = news[2]
	var turn := (news[3] as Quaternion).get_euler()
	_player.pitch = turn.x
	_player.yaw = turn.y
	_player.running = flags & Player.Flag.RUNNING != 0
	_player.pushing = flags & Player.Flag.PUSHING != 0
	_player.controls.holds_wheel = flags & Player.Flag.HOLDS_WHEEL != 0
	_player.controls.handbrake = flags & Player.Flag.HANDBRAKE != 0
	_player.controls.steer = news[5]
	if _player.crouching != (flags & Player.Flag.CROUCHING != 0):
		_player.set_crouching(not _player.crouching)
	_hear(flags & Player.Flag.IN_AIR != 0, flags & Player.Flag.DOWN != 0)
	_player.follow(news[0], Transform3D(Basis.IDENTITY, news[1] as Vector3))
	news = []


## Jumping, landing and falling over, as his own machine plays them (PlayerMovement).
func _hear(in_air: bool, down: bool) -> void:
	if in_air and _player.on_floor and _player.velocity.y > _player.tuning.jump_speed * 0.4:
		Audio.play(&"jump", _player.global_position)
	if not in_air and not _player.on_floor:
		_player.look.land(_fell)
	_player.on_floor = not in_air
	_fell = maxf(_fell, -_player.velocity.y) if in_air else 0.0
	_player.down = down
