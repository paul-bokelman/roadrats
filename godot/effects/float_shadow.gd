class_name FloatShadow
extends MeshInstance3D
## A round shadow on whatever is straight under somebody who floats, smaller the higher he is: the sun's own falls far beside him.

const SCENE := preload("res://effects/float_shadow.tscn")
const DEEPEST := 40.0               ## metres it looks down

var _player: Player
var _ray := PhysicsRayQueryParameters3D.new()


static func under(player: Player, from: Node) -> FloatShadow:
	var made := SCENE.instantiate() as FloatShadow
	made._player = player
	made._ray.collision_mask = Layers.WORLD | Layers.TRUCK | Layers.DECK
	made._ray.exclude = [player.mover.get_rid()]
	from.add_child(made)
	return made


## Every picture. His body stands on the still copy of the truck; what is under that is as far under him as he is drawn.
func follow() -> void:
	var tuning := Effect.TUNING
	_ray.from = _player.mover.global_position + Vector3.UP * 0.2
	_ray.to = _ray.from + Vector3.DOWN * DEEPEST
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	visible = not hit.is_empty()
	if not visible:
		return
	var high := maxf(_ray.from.y - 0.2 - (hit.position as Vector3).y, 0.0)
	var far := clampf(high / tuning.shadow_least_at, 0.0, 1.0)
	var up := hit.normal as Vector3
	var wide := lerpf(tuning.shadow_wide.x, tuning.shadow_wide.y, far) * _player.size
	var turned := Basis(Quaternion(Vector3.UP, up)) if up.y > 0.3 else Basis.IDENTITY
	global_transform = Transform3D(turned.scaled(Vector3.ONE * wide), _player.shown_transform().origin + Vector3.DOWN * high + up * 0.04)
	set_instance_shader_parameter(&"there", smoothstep(0.1, 0.8, high))
