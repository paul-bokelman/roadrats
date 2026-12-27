class_name RideFilm
extends Node3D
## Four on the truck through bends and hard stops: tools/film.sh /abs/out.mp4 res://cast/ride_film.tscn --view=bed|cab|door|behind|inside

const ALONG := 940.0
const STEERS := 0.55
const SPOTS: Array[Vector3] = [Vector3(0.62, 0.0, -0.4), Vector3(-0.62, 0.0, 0.75)]        ## left of the middle, _, ahead: one looks back, one ahead

var _time := 0.0
var _camera := Camera3D.new()
var _view := "bed"

@onready var _track: TestTrack = $Track


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--view="):
			_view = arg.get_slice("=", 1)
	_track.place(ALONG, 14.0)
	_track.box.put_at(Transform3D(Basis.IDENTITY, Vector3(-20, 0.1, -20)))
	_track.truck.script_controls = TruckControls.new()
	var crew: Array[Player] = [_track.players.me()]
	for slot in range(1, 4):
		crew.append(Player.create(slot, slot + 1))
		add_child(crew[slot])
	for each: Player in crew:
		each.local.input.script_intent = PlayerIntent.new()
		(each.look as PlayerFigure).figure.set_own(false)
	_track.truck.seats.sit(0, crew[0])
	_track.truck.seats.sit(1, crew[1])
	for i in SPOTS.size():
		_track.ride(crew[i + 2], SPOTS[i].x, SPOTS[i].z, PI * i)
	add_child(_camera)
	_camera.make_current()
	process_priority = 10


func _physics_process(delta: float) -> void:
	_time += delta
	var controls := _track.truck.script_controls
	var part := fmod(_time, 7.0)
	controls.go = -1.0 if part > 4.6 and part < 5.8 else 0.8
	controls.steer = STEERS if part > 0.8 and part < 1.9 else (-STEERS if part > 2.2 and part < 3.6 else 0.0)


func _process(_delta: float) -> void:
	var from := Vector3(0.0, 2.9, -2.6)
	var to := Vector3(0.0, 1.6, 0.4)
	if _view == "cab":
		from = Vector3(0.0, 2.35, 3.7)
		to = Vector3(0.0, 1.85, 1.7)
	elif _view == "door":
		from = Vector3(2.6, 2.3, 2.6)
		to = Vector3(0.3, 1.8, 1.35)
	elif _view == "behind":
		from = Vector3(1.5, 2.7, -0.3)
		to = Vector3(0.0, 1.95, 1.35)
	elif _view == "inside":
		from = Vector3(-0.1, 1.5, 2.0)
		to = Vector3(0.42, 1.3, 1.4)
	var frame := _track.truck.shown_transform()
	_camera.global_transform = Transform3D(Basis.IDENTITY, frame * from).looking_at(frame * to, frame.basis.y)
