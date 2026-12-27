class_name GroupPhoto
extends Node3D
## The end of a delivery: the crew lined up on the buyer's crosses before the rig, each as he is (out cold he lies there, dead he
## is a ghost), and one picture of it. The line is what is seen behind the results, too.

const SIZE := Vector2i(1000, 750)
const GHOSTLY := 0.55                 ## how much of a ghost isn't there
const HOVERS := 0.25                  ## metres
const TOPPLES := 2.2                 ## metres a second he goes down with
const FOV := 58.0
const CLOSER := 0.15                  ## metres each: the crosses are further apart than an arm round somebody reaches
const POSES: Array[FigureLounge.Pose] = [FigureLounge.Pose.ARM_ROUND, FigureLounge.Pose.THUMBS_UP,
		FigureLounge.Pose.ARMS_CROSSED, FigureLounge.Pose.CROUCHES]

var figures: Array[Figure] = []

var _place: TripPlace
var _marks: Dictionary[Figure, Transform3D] = {}
var _poses: Dictionary[Figure, FigureLounge.Pose] = {}      ## who can stand
var _side := Figure.Hand.RIGHT        ## of the first: where his friend is
var _camera := Camera3D.new()


## On every machine, once the run is delivered. The host brings the rig to its mark first.
static func line_up(place: TripPlace) -> GroupPhoto:
	var photo := GroupPhoto.new()
	photo.name = "GroupPhoto"
	place.add_child(photo)
	photo._setup(place)
	return photo


func _setup(place: TripPlace) -> void:
	_place = place
	var buyer: Stop = place.stops[-1]
	if Net.is_host():
		_park(buyer)
	var crosses := buyer.spots(StopSpot.PHOTO)
	var here: Array[Player] = []
	for player: Player in place.players.of_id.values():
		player.look.hide()
		if place.person(player) != null and not place.person(player).is_left:
			here.append(player)
	here.sort_custom(func(a: Player, b: Player) -> bool: return a.slot < b.slot)
	for i in here.size():                          # (fewer than there are crosses: in the middle of them)
		var along := i + (crosses.size() - here.size()) * 0.5
		var at := crosses[floori(along)].global_transform.interpolate_with(crosses[ceili(along)].global_transform, fposmod(along, 1.0))
		_stand(here[i], place.person(here[i]), at)
	_strike_poses()
	add_child(_camera)
	_camera.fov = FOV
	_camera.far = Desert.SIGHT
	_camera.global_transform = buyer.spot(StopSpot.CAMERA).global_transform
	_camera.make_current()


## Parked as the crosses want it; what isn't hitched stays where it is.
func _park(buyer: Stop) -> void:
	var truck := _place.truck
	for id: int in _place.players.of_id:
		truck.seats.empty(_place.players.of_id[id])
	truck.handbrake_on = true
	truck.put_at(buyer.parked(RigWay.nose_of(truck)).translated_local(Vector3.UP * 0.05))
	if _place.trailer.truck == truck:
		_place.trailer.put_behind(truck)


func _stand(player: Player, person: RunPerson, at: Transform3D) -> void:
	var figure := Figure.create(player.outfit)
	add_child(figure)
	figure.size = player.size
	figures.append(figure)
	if not person.is_alive():
		at.origin.y += HOVERS
		figure.floating = true
		for part: Node in figure.find_children("*", "GeometryInstance3D", true, false):
			(part as GeometryInstance3D).transparency = GHOSTLY
	_marks[figure] = at
	figure.pose(at.origin, at.basis.get_euler().y, Vector3.ZERO, 0.0)
	if person.is_alive() and person.state == RunPerson.State.DOWN:
		figure.fall(at.basis.z * TOPPLES + Vector3.UP)      # (on his back, feet to the camera)


## Who can stand does something; the first has his arm round the second, if there is one to have it round.
func _strike_poses() -> void:
	for i in figures.size():
		var figure := figures[i]
		if figure.floating or figure.flop != null:
			continue
		_poses[figure] = POSES[i]
	if figures.is_empty() or not _poses.has(figures[0]):
		return
	if figures.size() < 2 or not _poses.has(figures[1]):
		_poses[figures[0]] = FigureLounge.Pose.THUMBS_UP if figures.size() == 1 else FigureLounge.Pose.ARMS_CROSSED
		return
	var one := _marks[figures[0]]
	var other := _marks[figures[1]]
	var way := one.origin.direction_to(other.origin)
	_side = Figure.Hand.RIGHT if way.dot(one.basis.x) > 0.0 else Figure.Hand.LEFT
	_marks[figures[0]] = one.translated(way * CLOSER)
	_marks[figures[1]] = other.translated(-way * CLOSER)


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
