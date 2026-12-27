extends Node3D
## The place to judge the look in: a stretch of road, a gas station, rocks and stand-ins, under the real air.
##   tools/shot.sh /abs/out.png res://look/lab.tscn [--golden | --evening=0.5] [--graphics=0|1|2] [--from=x,y,z --at=x,y,z]
## Leaving the evening out shows midday. `--day` runs through a whole day (for tools/film.sh).

@export var day_seconds := 6.0

@onready var _air := $Air as DesertAir

var _running := false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--golden":
			_air.evening = 1.0
		elif arg == "--day":
			_running = true
		elif arg.begins_with("--evening="):
			_air.evening = arg.get_slice("=", 1).to_float()
		elif arg.begins_with("--graphics="):
			Settings.graphics = arg.get_slice("=", 1).to_int() as Settings.Graphics
	for i: int in Palette.PLAYERS.size():
		(get_node("Crew/Player%d" % (i + 1)) as GeometryInstance3D).set_instance_shader_parameter(&"tint", Palette.PLAYERS[i])


func _process(delta: float) -> void:
	if _running:
		_air.evening += delta / day_seconds
