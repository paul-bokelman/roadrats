extends Node
## Takes one picture of a scene and quits: tools/shot.sh. With --seconds it shows the scene that long instead, while the
## engine writes down every frame: tools/film.sh.

var _args: Dictionary[String, String] = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else ""
	var packed := load(_args.get("scene", "")) as PackedScene
	if packed == null:
		push_error("shot: no such scene: %s" % _args.get("scene", ""))
		get_tree().quit(1)
		return
	var scene := packed.instantiate()
	add_child(scene)
	if scene is Node3D and (get_viewport().get_camera_3d() == null or _args.has("from")):
		_frame(scene as Node3D)
	if _args.has("seconds"):
		for i in roundi(_args["seconds"].to_float() * Engine.physics_ticks_per_second):   # (game time: a film runs slower than a clock)
			await get_tree().physics_frame
		get_tree().quit()
		return
	for i in int(_args.get("frames", "30")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_args.get("out", "user://shot.png"))
	get_tree().quit()


## A camera, a sun and a sky for a scene that brings none.
func _frame(scene: Node3D) -> void:
	var box := _bounds(scene)
	var centre := box.get_center()
	var camera := Camera3D.new()
	add_child(camera)
	var from := centre + Vector3(0.9, 0.6, 1.0).normalized() * maxf(box.size.length(), 0.5) * 1.1
	if _args.has("from"):
		from = _vec(_args["from"])
	if _args.has("at"):
		centre = _vec(_args["at"])
	camera.look_at_from_position(from, centre)
	camera.make_current()
	if not scene.find_children("*", "WorldEnvironment", true, false).is_empty():
		return  # (a place: it has its own sky and sun)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.62, 0.64, 0.70)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.76, 0.85)
	world.environment.ambient_light_energy = 0.6
	add_child(world)


func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for found: Node in node.find_children("*", "VisualInstance3D", true, false) + [node]:
		var visual := found as VisualInstance3D
		if visual == null:
			continue
		var part := visual.global_transform * visual.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


func _vec(text: String) -> Vector3:
	var parts := text.split_floats(",")
	return Vector3(parts[0], parts[1], parts[2]) if parts.size() == 3 else Vector3.ZERO
