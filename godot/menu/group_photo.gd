class_name GroupPhoto
extends Node3D
## The end of a run: the crew lined up on the buyer's crosses before the rig, to both sides of the cargo, each as he is (out cold he
## lies there, dead he is a ghost), and one picture of it. What was lost is missing from it. The line is what is seen behind the results, too.

const SIZE := Vector2i(1000, 750)
const GHOSTLY := 0.55                 ## how much of a ghost isn't there
const GHOST := preload("res://look/shaders/ghost.gdshader")
const HOVERS := 0.25                  ## metres
const TOPPLES := 2.2                 ## metres a second he goes down with
const CARGO_AT := Vector3(0.0, 0.0, -0.8)       ## where the cargo stands, from the middle of the trailer's planks
const FOV := 71.0                    ## (the outer two whole, elbows and all)
## How far from the middle each stands along the crosses, metres: the cargo shows between them. By how many there are.
const PLACES: Array[Array] = [[], [-1.05], [-1.1, 1.05], [-1.85, -1.05, 1.1], [-1.85, -1.05, 1.05, 1.85]]
const POSES: Array[FigureLounge.Pose] = [FigureLounge.Pose.ARM_ROUND, FigureLounge.Pose.THUMBS_UP,
		FigureLounge.Pose.ARMS_CROSSED, FigureLounge.Pose.CROUCHES]

var figures: Array[Figure] = []

var _place: TripPlace
var _marks: Dictionary[Figure, Transform3D] = {}
var _poses: Dictionary[Figure, FigureLounge.Pose] = {}      ## who can stand
var _side := Figure.Hand.RIGHT        ## of the first: where his friend is
var _camera := Camera3D.new()


## On every machine, once the run is over. The host brings what is left of the rig to its mark first.
static func line_up(place: TripPlace, ending: RunEnding) -> GroupPhoto:
	var photo := GroupPhoto.new()
	photo.name = "GroupPhoto"
	place.add_child(photo)
	photo._setup(place, ending)
	return photo


func _setup(place: TripPlace, ending: RunEnding) -> void:
	_place = place
	var buyer: Stop = place.stops[-1]
	if not ending.is_delivered():                  # (they are anywhere)
		place.desert.prepare(buyer.global_position)
	if Net.is_host():
		_park(buyer, ending)
	var crosses := buyer.spots(StopSpot.PHOTO)
	var here: Array[Player] = []
	for player: Player in place.players.of_id.values():
		player.look.hide()
		if place.person(player) != null and not place.person(player).is_left:
			here.append(player)
	here.sort_custom(func(a: Player, b: Player) -> bool: return a.slot < b.slot)
	var row := crosses[0].global_position.direction_to(crosses[-1].global_position)
	var middle := crosses[0].global_transform
	middle.origin += row * row.dot(buyer.spot(StopSpot.TRAILER).global_position - middle.origin + _cargo_off(row))
	for i in here.size():
		_stand(here[i], place.person(here[i]), middle.translated(row * (PLACES[here.size()][i] as float)))
	_strike_poses()
	add_child(_camera)
	_camera.fov = FOV
	_camera.far = Desert.SIGHT
	_camera.global_transform = buyer.spot(StopSpot.CAMERA).global_transform
	_camera.global_position += row * row.dot(middle.origin - _camera.global_position)
	_camera.make_current()


## How far along the row the cargo stands from the middle of the trailer, parked.
func _cargo_off(row: Vector3) -> Vector3:
	var truck_parked := (_place.stops[-1] as Stop).parked(RigWay.nose_of(_place.truck))
	return row * row.dot(truck_parked.basis * CARGO_AT)


## Parked as the crosses want it. What isn't hitched stays where it is, and so does what was lost, with whatever it carries.
func _park(buyer: Stop, ending: RunEnding) -> void:
	var truck := _place.truck
	if ending.loss == RunEnding.Loss.TRUCK_IN_RAVINE:
		return
	for id: int in _place.players.of_id:
		truck.seats.empty(_place.players.of_id[id])
	truck.handbrake_on = true
	truck.put_at(buyer.parked(RigWay.nose_of(truck)).translated_local(Vector3.UP * 0.05))
	if _place.trailer.truck != truck:
		return
	if ending.is_delivered() or _place.cargo.ride != _place.trailer:
		_place.trailer.put_behind(truck)
	else:
		_place.trailer.uncouple()


func _stand(player: Player, person: RunPerson, at: Transform3D) -> void:
	var figure := Figure.create(player.outfit)
	add_child(figure)
	figure.size = player.size
	figures.append(figure)
	if not person.is_alive():
		at.origin.y += HOVERS
		figure.floating = true
		for part: Node in figure.find_children("*", "MeshInstance3D", true, false):
			_see_through(part as MeshInstance3D)
	_marks[figure] = at
	figure.pose(at.origin, at.basis.get_euler().y, Vector3.ZERO, 0.0)
	if person.is_alive() and person.state == RunPerson.State.DOWN:
		figure.fall(at.basis.z * TOPPLES + Vector3.UP)      # (on his back, feet to the camera)


func _see_through(part: MeshInstance3D) -> void:
	for i in part.mesh.get_surface_count():
		var pale := part.get_active_material(i).duplicate() as ShaderMaterial
		pale.shader = GHOST                 # (it takes the same numbers)
		pale.set_shader_parameter(&"there", 1.0 - GHOSTLY)
		part.set_surface_override_material(i, pale)


## Who can stand does something; the first has his arm round the second, if there is one to have it round.
func _strike_poses() -> void:
	for i in figures.size():
		var figure := figures[i]
		if figure.floating or figure.flop != null:
			continue
		_poses[figure] = POSES[i]
	if figures.is_empty() or not _poses.has(figures[0]):
		return
	if figures.size() < 3 or not _poses.has(figures[1]):           # (two stand to both sides of the cargo)
		_poses[figures[0]] = FigureLounge.Pose.THUMBS_UP if figures.size() == 1 else FigureLounge.Pose.ARMS_CROSSED
		return
	var one := _marks[figures[0]]
	var other := _marks[figures[1]]
	var way := one.origin.direction_to(other.origin)
	_side = Figure.Hand.RIGHT if way.dot(one.basis.x) > 0.0 else Figure.Hand.LEFT


## The flash: hands before their faces. After the picture is taken.
func flinch() -> void:
	for figure: Figure in _poses:
		figure.flinch()


func _process(delta: float) -> void:
	for figure: Figure in _marks:
		var at := _marks[figure]
		if _poses.has(figure):
			figure.lounge(_poses[figure], -1.0, _side)
		figure.pose(at.origin, at.basis.get_euler().y, Vector3.ZERO, delta)


## The picture, from where the camera stands, without a word on it. null without a screen to draw on.
func take() -> Texture2D:
	Audio.play(&"photo", _camera.global_position)
	if DisplayServer.get_name() == "headless":
		return null
	var dark_room := SubViewport.new()
	dark_room.size = SIZE
	dark_room.world_3d = get_world_3d()
	dark_room.msaa_3d = Viewport.MSAA_4X
	dark_room.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(dark_room)
	var eye := _camera.duplicate() as Camera3D
	dark_room.add_child(eye)
	eye.global_transform = _camera.global_transform
	eye.make_current()
	await RenderingServer.frame_post_draw
	var picture := ImageTexture.create_from_image(dark_room.get_texture().get_image())
	dark_room.queue_free()
	return picture
