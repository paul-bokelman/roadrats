extends Node3D
## Something that moves, to try tools/film.sh with: a box goes from left to right in four seconds, turning a little.

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	var box := %Box as Node3D
	box.position = Vector3(-3.0 + 1.5 * _time, 0.9, 0.0)
	box.rotation.y = _time
