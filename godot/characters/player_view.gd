class_name PlayerView
extends Camera3D
## What the local player sees. It is placed for every picture, from the same truck and trailer that are drawn in it: on a deck, the deck
## stands still in his eyes and the world goes past.

const LEAN_SECONDS := 0.12          ## his head takes the ride's tilt this fast
const DOWN_EYES := 0.35             ## metres over the ground, on his back
const DOWN_ROLL := 0.9              ## radians

var _player: Player
var _tuning: PlayerTuning
var _lean := Quaternion.IDENTITY    ## the tilt of what he stands on, seen from its heading
var _height := 0.0
var _ahead := Vector3.ZERO          ## leaning over the wheel, seen from what he is on
var _low := 0.0                     ## 1: on his back
var _steps := 0.0
var _dip := 0.0
var _wide := 0.0                    ## degrees, from running
var _dip_speed := 0.0
var _sight := PlayerModifier.Sight.new()


func setup(player: Player) -> void:
	_player = player
	_tuning = player.tuning
	_height = player.eye_height()
	top_level = true
	near = 0.05
	far = 4000.0
	cull_mask = 0xFFFFF & ~PlayerLook.OWN_LAYER


## His knees give after landing this fast.
func dip(speed: float) -> void:
	_dip_speed -= clampf(speed * 0.2, 0.0, 1.4)


func _process(delta: float) -> void:
	var at := _player.shown_transform()
	var heading := 0.0
	var lean := Quaternion.IDENTITY
	if _player.ride != null:              # (a ghost turns with the truck, but doesn't lean)
		var frame := _player.ride.shown_transform().basis
		heading = frame.get_euler().y
		lean = Quaternion.IDENTITY if _player.ghost else (Basis(Vector3.UP, -heading) * frame).get_rotation_quaternion()
	_lean = _lean.slerp(lean, 1.0 - exp(-delta / LEAN_SECONDS))
	var up := Basis(Vector3.UP, heading) * (Basis(lean) if _player.ride != null else Basis.IDENTITY) * Vector3.UP
	_height = lerpf(_height, _player.eye_height(), 1.0 - exp(-14.0 * delta))
	_low = move_toward(_low, 1.0 if _player.down else 0.0, delta / (0.18 if _player.down else _tuning.up_seconds))
	_dip_speed = (_dip_speed - _dip * 140.0 * delta) * exp(-12.0 * delta)
	_dip += _dip_speed * delta
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length() if _player.on_floor and _player.seat == null and not _player.down else 0.0
	_steps += speed * delta * 1.9 / _player.size
	var bob := absf(sin(_steps)) * _tuning.bob * clampf(speed / _tuning.walk_speed, 0.0, 1.4)
	var lies := smoothstep(0.0, 1.0, _low)
	_ahead = _ahead.lerp(_player.leaning(), 1.0 - exp(-14.0 * delta))
	global_position = at.origin + (Basis(Vector3.UP, heading) * Basis(lean) if _player.ride != null else Basis.IDENTITY) * _ahead + up * (lerpf(_height, DOWN_EYES * _player.size, lies) + _dip - bob)
	var level := Quaternion.IDENTITY.slerp(_lean, 1.0 - _tuning.level)
	global_basis = Basis(Vector3.UP, heading) * Basis(level) * Basis.from_euler(Vector3(_player.pitch, _player.yaw, DOWN_ROLL * lies))
	var fast := clampf((speed - _tuning.walk_speed) / (_tuning.run_speed - _tuning.walk_speed), 0.0, 1.0)
	_wide = lerpf(_wide, _tuning.fov_run * fast, 1.0 - exp(-8.0 * delta))
	_sight.clear()
	for modifier: PlayerModifier in _player.local.modifiers:
		modifier.see(_sight, delta)
	global_basis *= Basis.from_euler(_sight.turn)
	global_position += global_basis * _sight.offset
	fov = clampf((Settings.field_of_view + _wide) * _sight.scale, 10.0, 150.0)
