extends Node3D
## Lays out every piece of the kit in rows, for one picture: tools/shot.sh /abs/out.png res://kit/catalogue.tscn

const NEAREST := 4.0                 ## metres: few pieces, and the camera still keeps its distance

@export var row_width := 34.0       ## metres
@export var gap := 0.8
@export var steepness := 32.0       ## degrees the camera looks down
@export var closeness := 1.0        ## less than 1 = nearer


func _ready() -> void:
	var at := Vector3.ZERO
	var deep := 0.0
	var all := AABB()
	for piece: Node3D in _tallest_first():
		var box := Kit.bounds(piece)
		if at.x > 0.0 and at.x + box.size.x > row_width:
			at = Vector3(0.0, 0.0, at.z + deep + gap)
			deep = 0.0
		piece.position = at - Vector3(box.position.x, minf(box.position.y, 0.0), box.position.z)
		add_child(piece)
		all = all.merge(AABB(at, box.size))
		at.x += box.size.x + gap
		deep = maxf(deep, box.size.z)
	var camera := $Camera as Camera3D
	var back := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(steepness))
	var middle := all.get_center() * Vector3(1.0, 0.5, 1.0)
	camera.look_at_from_position(middle + back * maxf(all.size.x, NEAREST) * closeness, middle)


func _tallest_first() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for path: String in Kit.pieces():
		var piece := (load(path) as PackedScene).instantiate() as Node3D
		if piece is RigidBody3D:
			(piece as RigidBody3D).freeze = true
		out.append(piece)
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool: return Kit.bounds(a).size.y > Kit.bounds(b).size.y)
	return out
