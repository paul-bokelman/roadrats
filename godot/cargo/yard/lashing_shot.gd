extends Node3D
## A heavy box roped to the trailer, to look at the ropes: tools/shot.sh /abs/out.png res://cargo/yard/lashing_shot.tscn
##   --loose=0.8: so far worked loose (0 tight)        --eye=x,y,z --aim=x,y,z: the camera, seen from the trailer

@onready var track: TestTrack = $Track


func _ready() -> void:
	var lashing := Lashing.give(track.box, track.trailer, 2)
	var from := Vector3(3.2, 2.4, -2.6)
	var at := Vector3(0.0, 1.3, 0.0)
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--loose="):
			lashing.jolt(value.to_float())
		elif arg.begins_with("--eye=") or arg.begins_with("--aim="):
			var parts := value.split_floats(",")
			var place := Vector3(parts[0], parts[1], parts[2])
			from = place if arg.begins_with("--eye=") else from
			at = place if arg.begins_with("--aim=") else at
	var camera := Camera3D.new()
	add_child(camera)
	var seen := track.trailer.global_transform
	camera.look_at_from_position(seen * from, seen * at)
	camera.current = true
