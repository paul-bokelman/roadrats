class_name EventsRehearsal
extends Node3D
## Draws once, while the place loads, what the road events will show: dust, the dust devil, the haze inside it; and a friend who turns see-through. The graphics
## card prepares each kind of surface the first time it is drawn, and that would be felt as a jerk in the middle of the drive.
## A few millimetres large, before the camera, for a few pictures; then it is gone.

const PICTURES := 5
const AWAY := 2.0                           ## metres from the camera
const SMALL := 0.001

var _drawn := 0


static func hold(on: Node) -> void:
	if DisplayServer.get_name() != "headless":
		on.add_child(EventsRehearsal.new())


func _ready() -> void:
	name = "Rehearsal"
	add_child(DustDevilLook.sample())
	add_child(FigureVeil.sample())          # (a friend right before the camera)
	add_child(Vultures.over(Vector3.ZERO, 1, 0.0, 0.3, 1))
	var dust := DustPuff.trail(self, 8, Vector3.ONE, 1.0)
	dust.local_coords = true
	dust.preprocess = 1.0
	dust.emitting = true


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	global_transform = camera.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * SMALL), Vector3.FORWARD * AWAY)
	_drawn += 1
	if _drawn > PICTURES:
		queue_free()
