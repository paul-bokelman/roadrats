extends Node3D
## Every thing of ours beside the truck, under the game's own air: to judge the props' look. Nothing here is physics.
##   tools/shot.sh /abs/out.png res://things/lineup.tscn [--time=0.6] [--from=x,y,z --at=x,y,z]
##   ... res://things/lineup.tscn --small --from=3.5,1.6,6 --at=3.5,0.1,0   only what is under 30 cm, in one row across the
##   road's edge (half on tar, half on sand), as a person standing 6 m off sees it: can each be found?
## --time is DesertAir.day: 0 midday (the default), 0.6 golden hour. Small things stand in front, big ones behind, planks lie
## before them all. The truck's parts and the statue's pieces are their owners' and are left out.

const ROWS: Dictionary[ThingDef.Size, Vector3] = {       ## where a size's first row stands, how far apart, how many a row
	ThingDef.Size.ONE_HAND: Vector3(3.9, 0.6, 9), ThingDef.Size.TWO_HANDS: Vector3(1.7, 1.2, 5), ThingDef.Size.HEAVY: Vector3(-1.4, 1.9, 4)}
const LEFT := -0.4
const EDGE := 3.5                     ## metres from the middle of the lab's road to where its tar ends
const SMALL := 0.3                    ## metres: under this a thing is hard to find on the ground


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--time="):
			($Air as DesertAir).day = arg.get_slice("=", 1).to_float()
	if "--small" in OS.get_cmdline_user_args():
		_small_row()
		return
	var at: Dictionary[ThingDef.Size, int] = {}
	var long := 0
	for id: StringName in Content.ids(&"thing"):
		if String(id).begins_with("part_") or String(id).begins_with("statue_"):
			continue
		var def := Content.find(&"thing", id) as ThingDef
		var piece := def.piece.instantiate() as Node3D
		for shape: Node in piece.find_children("*", "CollisionShape3D", true, false):
			shape.free()
		add_child(piece)
		if def.lays or id == &"plank_half":
			piece.position = Vector3(LEFT + 1.4 + long * 2.9, 0.0, 4.9)
			piece.rotation.y = 0.12 - long * 0.2
			long += 1
			continue
		var row := ROWS[def.size]
		var i: int = at.get(def.size, 0)
		var many := int(row.z)
		piece.position = Vector3(LEFT + (i % many + 0.4 * (i / many % 2)) * row.y, 0.0, row.x - (i / many) * row.y * 1.1)
		piece.rotation.y = 0.35 * sin(i * 5.0)
		at[def.size] = i + 1


## Only the small ones, side by side.
func _small_row() -> void:
	$Truck.queue_free()
	var small: Array[Node3D] = []
	for id: StringName in Content.ids(&"thing"):
		var def := Content.find(&"thing", id) as ThingDef
		if String(id).begins_with("part_") or String(id).begins_with("statue_") or def.size != ThingDef.Size.ONE_HAND:
			continue
		var piece := def.piece.instantiate() as Node3D
		for shape: Node in piece.find_children("*", "CollisionShape3D", true, false):
			shape.free()
		if not def.looks.is_empty():
			piece.add_child(def.looks[0].instantiate())
		add_child(piece)
		if def.glints:                                   # (as it lies loose in the game: a pale rim)
			for model: GeometryInstance3D in piece.find_children("*", "GeometryInstance3D", true, false):
				model.material_overlay = Thing.GLINT
		var box := AABB()
		for model: VisualInstance3D in piece.find_children("*", "VisualInstance3D", true, false):
			if model.is_visible_in_tree():
				box = box.merge(model.global_transform * model.get_aabb()) if box.has_volume() else model.global_transform * model.get_aabb()
		if box.get_longest_axis_size() < SMALL:
			small.append(piece)
		else:
			piece.queue_free()
	for i in small.size():
		small[i].position = Vector3(EDGE + (i - (small.size() - 1) * 0.5) * 0.42, 0.0, 0.0)
		small[i].rotation.y = 0.5 * sin(i * 3.0)
