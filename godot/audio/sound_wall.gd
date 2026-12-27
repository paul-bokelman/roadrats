class_name SoundWall
extends Node
## Beside a source that a wall may stand before: then it loses its top and a little of its level. The source gets a bus of its
## own for that. Audio.muffle(source) makes one; it goes with the source.

static var _count := 0

var _source: AudioStreamPlayer3D
var _tuning: AudioTuning
var _bus := ""
var _filter := AudioEffectLowPassFilter.new()
var _behind := 0.0                        ## as heard now
var _to := 0.0
var _since := 0.0
var _ray := PhysicsRayQueryParameters3D.new()


func setup(source: AudioStreamPlayer3D, tuning: AudioTuning) -> void:
	_source = source
	_tuning = tuning
	_count += 1
	_bus = "Wall%d" % _count
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, _bus)
	AudioServer.set_bus_send(index, source.bus)
	AudioServer.add_bus_effect(index, _filter)
	source.bus = StringName(_bus)
	_ray.collision_mask = Layers.WORLD
	_since = tuning.wall_every
	_apply()


func _exit_tree() -> void:
	var index := AudioServer.get_bus_index(_bus)
	if index >= 0:
		AudioServer.remove_bus(index)


func _physics_process(delta: float) -> void:
	_since += delta
	if _since >= _tuning.wall_every:
		_since = 0.0
		_look()
	if _behind != _to:
		_behind = move_toward(_behind, _to, delta / _tuning.wall_seconds)
		_apply()


func _look() -> void:
	var ears := get_viewport().get_camera_3d()
	if ears == null or ears.global_position.distance_to(_source.global_position) > _source.max_distance and _source.max_distance > 0.0:
		return
	_ray.from = ears.global_position
	_ray.to = _source.global_position
	var hit := _source.get_world_3d().direct_space_state.intersect_ray(_ray)
	# (what it stands in or on isn't a wall)
	_to = 1.0 if not hit.is_empty() and (hit["position"] as Vector3).distance_to(_ray.to) > _tuning.wall_near else 0.0


func _apply() -> void:
	var index := AudioServer.get_bus_index(_bus)
	_filter.cutoff_hz = exp(lerpf(log(SoundRoom.OPEN), log(_tuning.wall_cutoff), _behind))
	AudioServer.set_bus_effect_enabled(index, 0, _behind > 0.0)
	AudioServer.set_bus_volume_db(index, _tuning.wall_db * _behind)
