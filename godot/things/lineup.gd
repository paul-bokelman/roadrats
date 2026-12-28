extends Node3D
## Every thing of ours beside the truck, under the game's own air: to judge the props' look. Nothing here is physics.
##   tools/shot.sh /abs/out.png res://things/lineup.tscn [--time=0.6] [--from=x,y,z --at=x,y,z]
## --time is DesertAir.day: 0 midday (the default), 0.6 golden hour. Small things stand in front, big ones behind, planks lie
## before them all. The truck's parts and the statue's pieces are their owners' and are left out.

const ROWS: Dictionary[ThingDef.Size, Vector3] = {       ## where a size's first row stands, how far apart, how many a row
	ThingDef.Size.ONE_HAND: Vector3(3.9, 0.6, 9), ThingDef.Size.TWO_HANDS: Vector3(1.7, 1.2, 5), ThingDef.Size.HEAVY: Vector3(-1.4, 1.9, 4)}
const LEFT := -0.4


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--time="):
			($Air as DesertAir).day = arg.get_slice("=", 1).to_float()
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
