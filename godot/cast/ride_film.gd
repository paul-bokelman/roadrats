class_name RideFilm
extends Node3D
## Four on the truck through bends and hard stops: tools/film.sh /abs/out.mp4 res://cast/ride_film.tscn --view=bed|cab

const ALONG := 940.0
const STEERS := 0.55
const SPOTS: Array[Vector3] = [Vector3(0.62, 0.0, -0.4), Vector3(-0.62, 0.0, 0.75)]        ## left of the middle, _, ahead: one looks back, one ahead

var _time := 0.0
var _camera := Camera3D.new()
var _cab := false

@onready var _track: TestTrack = $Track


func _ready() -> void:
	_cab = "--view=cab" in OS.get_cmdline_user_args()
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
	var from := Vector3(0.0, 2.25, 3.7) if _cab else Vector3(0.0, 2.9, -2.6)
	var to := Vector3(0.0, 1.75, 1.7) if _cab else Vector3(0.0, 1.6, 0.4)
	var frame := _track.truck.shown_transform()
	_camera.global_transform = Transform3D(Basis.IDENTITY, frame * from).looking_at(frame * to, frame.basis.y)
