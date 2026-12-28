extends Node3D
## The desert's pieces in rows under the real air, beside a truck-sized box (red) and a person-high post (blue):
##   tools/shot.sh /abs/out.png res://kit/desert_show.tscn --only=mark_ [--golden] [--row=120] [--side] [--closeness=0.8]
## --only takes the beginnings of names, separated by commas; none shows every piece.

const SAND := Color(0.88, 0.68, 0.50)


func _ready() -> void:
	var only := PackedStringArray()
	var row := 0.0
	var closeness := 0.8
	var side := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.get_slice("=", 1).split(",")
		elif arg.begins_with("--row="):
			row = arg.get_slice("=", 1).to_float()
		elif arg.begins_with("--closeness="):
			closeness = arg.get_slice("=", 1).to_float()
		elif arg == "--golden":
			($Air as DesertAir).evening = 1.0
		elif arg == "--side":
			side = true
	var pieces: Array[Node3D] = []
	var widest := 0.0
	for path: String in Kit.pieces(&"desert"):
		var name_ := path.get_file().get_basename()
		if only.is_empty() or Array(only).any(func(start: String) -> bool: return name_.begins_with(start)):
			var piece := (load(path) as PackedScene).instantiate() as Node3D
			pieces.append(piece)
			widest = maxf(widest, Kit.bounds(piece).size.x)
	if row <= 0.0:
		row = maxf(widest * 3.2, 12.0)
	var gap := widest * 0.12 + 0.4
	var at := Vector3.ZERO
	var deep := 0.0
	var all := AABB()
	for piece: Node3D in pieces:
		var box := Kit.bounds(piece)
		if at.x > 0.0 and at.x + box.size.x > row:
			at = Vector3(0.0, 0.0, at.z - deep - gap)
			deep = 0.0
		piece.position = at - Vector3(box.position.x, 0.0, box.end.z)
		add_child(piece)
		all = all.merge(AABB(at - Vector3(0.0, 0.0, box.size.z), box.size))
		at.x += box.size.x + gap
		deep = maxf(deep, box.size.z)
	($Truck as Node3D).position = Vector3(all.end.x + 3.0, 0.0, all.end.z - 4.0)
	($Person as Node3D).position = Vector3(all.end.x + 6.0, 0.0, all.end.z - 1.0)
	var ground := $Ground as MeshInstance3D
	ground.position = all.get_center() * Vector3(1.0, 0.0, 1.0)
	var camera := $Camera as Camera3D
	var middle := all.get_center() * Vector3(1.0, 0.7, 1.0) + Vector3(4.0, 0.0, 0.0)
	var back := Vector3(0.9, 0.12, 0.42).normalized() if side else Vector3(0.0, 0.34, 0.94).normalized()
	camera.far = 9000.0
	camera.look_at_from_position(middle + back * maxf(maxf(all.size.x + 9.0, all.size.y * 2.2), 5.0) * closeness * 1.25, middle)
