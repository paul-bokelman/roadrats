class_name DustPuff
extends CPUParticles3D
## Dust kicked up: once where something falls or hits, or behind something that runs.

const SCENE := preload("res://events/dust_puff.tscn")


## Once. strength: 0 to 1.
static func burst(from: Node, at: Vector3, strength: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var puff := SCENE.instantiate() as DustPuff
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.amount = roundi(lerpf(4.0, 14.0, strength))
	puff.lifetime = 1.6
	puff.emission_box_extents = Vector3(1.0, 0.2, 0.6) * (0.5 + strength)
	puff.scale_amount_min = 0.7 + strength
	puff.scale_amount_max = 1.4 + strength * 1.6
	from.add_child(puff)
	puff.global_position = at
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


## Behind something: move it along, and set `emitting`. rises: how much faster than usual.
static func trail(from: Node, many: int, area: Vector3, size: float, rises := 1.0) -> DustPuff:
	var puff := SCENE.instantiate() as DustPuff
	puff.amount = many
	puff.emission_box_extents = area
	puff.scale_amount_min *= size
	puff.scale_amount_max *= size
	puff.gravity *= rises
	puff.initial_velocity_max *= rises
	from.add_child(puff)
	return puff
