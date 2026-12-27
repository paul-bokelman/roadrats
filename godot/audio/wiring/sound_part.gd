class_name SoundPart
extends Node
## One system's sounds: it listens to what that system says, and plays. Four times a second it may look about (look());
## what must follow smoothly has its own _process.

const T: WiringTuning = preload("res://audio/wiring/wiring_tuning.tres")
const LOOKS_EVERY := 0.25

var _since := randf() * LOOKS_EVERY


func _physics_process(delta: float) -> void:
	_since += delta
	if _since >= LOOKS_EVERY:
		look(_since)
		_since = 0.0


func look(_delta: float) -> void:
	pass


## In a moment, unless this or who it is about is gone by then (a friend may leave in between).
func after(seconds: float, what: Callable, about: Node = self) -> void:
	var wait := create_tween().bind_node(about)
	wait.tween_interval(maxf(seconds, 0.001))
	wait.tween_callback(what)


static func any(between: Vector2) -> float:
	return randf_range(between.x, between.y)


## The menu's eye stands far from the truck: what is small there is brought this near, from its own side.
func near_ears(what: Vector3) -> Vector3:
	return ears().move_toward(what, T.menu_near)


## Where this machine's ears are.
func ears() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position if camera != null else Vector3.ZERO
