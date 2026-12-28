class_name StopBell
extends StaticBody3D
## The bell on a counter: a punch at it (Punchable) rings it. It dips, the stop says so (Stop.bell_rang) on every machine,
## and a keeper who has his back turned comes round. The host decides; it runs nothing.

const AGAIN := 0.25                  ## seconds before it rings again

var _rang := -AGAIN


## Seconds of the game, as its physics counts them.
func _now() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)


func _ready() -> void:
	($Punchable as Punchable).punched.connect(func(_by: Node, _way: Vector3) -> void: strike())


## Host: it is struck.
func strike() -> void:
	if Net.is_host() and _now() - _rang >= AGAIN:
		Net.tell_all(self, &"ring", [])


# --- On every machine ---------------------------------------------------------------------------------------------------

func ring() -> void:
	_rang = _now()
	var model := $Model as Node3D
	var dips := create_tween()
	dips.tween_property(model, ^"position:y", -0.03, 0.04)
	dips.tween_property(model, ^"position:y", 0.0, 0.14)
	var node := get_parent()
	while node != null and not node is Stop:
		node = node.get_parent()
	if node != null:
		(node as Stop).bell_rang.emit(global_position + Vector3.UP * 0.1)
