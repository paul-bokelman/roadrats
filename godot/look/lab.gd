extends Node3D
## The place to judge the look in: a stretch of road, a gas station, rocks and stand-ins, under the real air.
##   tools/shot.sh /abs/out.png res://look/lab.tscn [--golden | --evening=0.5] [--graphics=0|1|2] [--from=x,y,z --at=x,y,z]
## Leaving the evening out shows midday. `--day` runs through a whole day (for tools/film.sh). `--drive` moves the camera up the road.
## `--costs` prints what each graphics level and effect takes on the graphics card, in milliseconds.

const DRIVE_SPEED := 18.0                ## metres a second

@export var day_seconds := 6.0

@onready var _air := $Air as DesertAir

var _running := false
var _driving := false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--golden":
			_air.evening = 1.0
		elif arg == "--day":
			_running = true
		elif arg == "--drive":
			_driving = true
		elif arg == "--costs":
			_costs.call_deferred()
		elif arg.begins_with("--evening="):
			_air.evening = arg.get_slice("=", 1).to_float()
		elif arg.begins_with("--graphics="):
			Settings.graphics = arg.get_slice("=", 1).to_int() as Settings.Graphics
	for i: int in Palette.PLAYERS.size():
		(get_node("Crew/Player%d" % (i + 1)) as GeometryInstance3D).set_instance_shader_parameter(&"tint", Palette.PLAYERS[i])


func _process(delta: float) -> void:
	if _running:
		_air.evening += delta / day_seconds
	if _driving:
		get_viewport().get_camera_3d().position.z -= DRIVE_SPEED * delta


func _costs() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var air := _air.environment
	var best: Dictionary[String, float] = {}
	for turn in 6:                              # (whatever else the card is doing disturbs some of them: the lowest counts)
		for level: String in Settings.Graphics:
			Settings.graphics = Settings.Graphics[level]
			await _measured(level, best)
		Settings.graphics = Settings.Graphics.MEDIUM
		air.ssao_enabled = false
		await _measured("medium without contact shade", best)
		air.ssao_enabled = true
		air.glow_enabled = false
		await _measured("medium without bloom", best)
		air.glow_enabled = true
		_air.sun.shadow_enabled = false
		await _measured("medium without shadows", best)
		_air.sun.shadow_enabled = true
	for what: String in best:
		print("COST %s: %.2f ms" % [what, best[what]])
	get_tree().quit()


func _measured(what: String, best: Dictionary[String, float]) -> void:
	for i in 70:
		await get_tree().process_frame
		if i >= 20:
			best[what] = minf(best.get(what, INF), RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
