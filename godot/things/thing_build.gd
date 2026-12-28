class_name ThingBuild
## A thing is put together as its def says, once, when it comes into the world: the piece is taken apart (its shapes are the
## body's, its models the look's), and what the def asks for besides is made: what is in it, a lid, a way to use it where
## it lies, the ground it is when it lies still.


static func make(thing: Thing) -> void:
	var def := thing.def
	var solid := thing.solid
	var look := thing.look
	var piece := def.piece.instantiate()
	for part: Node in piece.get_children():
		var shape := part as CollisionShape3D
		part.owner = null
		piece.remove_child(part)
		(solid if shape != null else look).add_child(part)
	piece.free()
	if not def.looks.is_empty():
		look.add_child(def.looks[posmod(String(thing.name).hash(), def.looks.size())].instantiate())
	thing.parts = ThingParts.new(thing)
	if def.empty_look != null:
		thing.parts.add_empty(thing)
	var size := HoldPose.box(solid).size
	for model: GeometryInstance3D in look.find_children("*", "GeometryInstance3D", true, false):
		if def.is_small():
			model.visibility_range_end = Thing.SMALL_SIGHT
		if size[size.max_axis_index()] < Thing.NO_SHADOW:
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	solid.mass = def.mass
	solid.angular_damp = Thing.TUNING.turns_least if def.rolls else Thing.TUNING.turns_most
	var feel := PhysicsMaterial.new()
	feel.friction = def.friction
	feel.bounce = def.bounce
	solid.physics_material_override = feel
	if def.amount > 0.0:
		thing.contents = ThingContents.new(thing)
	if def.opens != 0.0:
		thing.lid = ThingLid.new()
		thing.lid.name = "Lid"
		thing.add_child(thing.lid)
		thing.lid.setup(thing)
	if thing.lid != null or def.gives != &"" or def.is_small():
		var use := ThingUse.new()
		use.name = "Use"
		use.setup(thing)
		solid.add_child(use)
	if def.lays:
		thing.ground = ThingGround.new()
		thing.ground.setup(thing)
