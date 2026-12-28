class_name StopBell
extends StaticBody3D
## The bell on a counter: a punch at it (Punchable) rings it. It dips, the stop says so (Stop.bell_rang) on every machine,
## and a keeper who has his back turned comes round. The host decides; it runs nothing.

const AGAIN := 250                   ## milliseconds before it rings again

var _rang := -AGAIN


func _ready() -> void:
	($Punchable as Punchable).punched.connect(func(_by: Node, _way: Vector3) -> void: strike())


## Host: it is struck.
func strike() -> void:
	if Net.is_host() and Time.get_ticks_msec() - _rang >= AGAIN:
		Net.tell_all(self, &"ring", [])


# --- On every machine ---------------------------------------------------------------------------------------------------

func ring() -> void:
	_rang = Time.get_ticks_msec()
	var model := $Model as Node3D
	var dips := create_tween()
	dips.tween_property(model, ^"position:y", -0.03, 0.04)
	dips.tween_property(model, ^"position:y", 0.0, 0.14)
	var node := get_parent()
	while node != null and not node is Stop:
		node = node.get_parent()
	if node != null:
		(node as Stop).bell_rang.emit(global_position + Vector3.UP * 0.1)
