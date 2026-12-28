class_name Desert
extends Node3D
## The whole region for one run: the road, the land round it and what stands on it. It loads round the camera, and is solid
## round everything that is followed. For its light, put look/desert_air.tscn beside it.
##   var desert := Desert.new(); add_child(desert); desert.build(seed)
##   desert.follow(truck)                     the ground stays solid under it (players, the truck, animals)
##   desert.road.slot(&"stop_1").place        where a stop goes; desert.road.at(metres), .nearest(position)

const T: WorldTuning = preload("res://world/world_tuning.tres")
const OFTEN := 0.2                        ## seconds between two looks at who is where
const SIGHT := 9000.0                     ## a camera has to see this far

var road: Road
var land: Land
var _followed: Array[Node3D] = []
var _ground := Ground.new()
var _solid := SolidGround.new()
var _scenery := Scenery.new()
var _since := 0.0
var bare := false                         ## the land alone, with nothing standing on it: for looking at it


## Lays the road and the land. eye: where the camera will be first (the start, if nothing is said). Under a second or two:
## behind a loading screen.
func build(seed_to_use: int, eye := Vector3.INF) -> void:
	SceneryModels.load_all()
	road = Road.make(seed_to_use)
	land = Land.new(road)
	var bed := RoadBed.new()
	bed.name = "RoadBed"
	bed.land = land
	add_child(bed)
	bed.build()
	_ground.name = "Ground"
	_ground.land = land
	add_child(_ground)
	_solid.name = "SolidGround"
	_solid.land = land
	_solid.reach = T.solid_reach
	add_child(_solid)
	for gash: Gash in road.gashes:
		add_child(Drop.along(gash, land))
	add_child(Drop.along_rims(road))
	if not bare:
		_scenery.name = "Scenery"
		_scenery.plan = SceneryPlan.new(land)
		add_child(_scenery)
		_scenery.build_giants()
		add_child(Drop.between_legs(_scenery.plan.falls))
	add_child(RavineDeck.new(road))
	prepare(eye if eye.is_finite() else road.slot(&"start").place.origin)


## Waits until all that is seen and solid round a place is there: before putting somebody down far from everyone.
func prepare(place: Vector3) -> void:
	_ground.look_from(place, true)
	if not bare:
		_scenery.look_from(place, true)
	prepare_solid(place)


## Only what is solid: for something that isn't followed yet.
func prepare_solid(place: Vector3) -> void:
	var places := _places()
	places.append(place)
	_solid.surround(places)
	if not bare:
		_scenery.surround(places, T.solid_reach)


## Keeps the land solid round something that moves. It is let go when it leaves the scene.
func follow(thing: Node3D) -> void:
	if thing not in _followed:
		_followed.append(thing)
		thing.tree_exiting.connect(unfollow.bind(thing), CONNECT_ONE_SHOT)
	_solid.surround(_places())


func unfollow(thing: Node3D) -> void:
	_followed.erase(thing)


## The top of the ground or the road at a place on the map.
func height(x: float, z: float) -> float:
	var at := Vector3(x, 0.0, z)
	var metres := road.nearest(at)
	var on := road.at(metres).origin
	if Vector2(on.x - x, on.z - z).length() < Road.HALF_WIDTH + 1.5 and not road.is_over_ravine(metres):
		return on.y
	return land.height(x, z)


## What a wheel or a foot is on there: &"tar", &"dirt", &"sand", &"soft_sand" or &"rock".
func surface(position: Vector3) -> StringName:
	var metres := road.nearest(position)
	var across := (road.at(metres).affine_inverse() * position).x
	if maxf(road.soft(metres, across), land.soft(position.x, position.z, absf(across))) > 0.35:
		return &"soft_sand"
	if absf(across) < Road.HALF_WIDTH + 0.4 and not road.is_over_ravine(metres):
		return &"tar" if road.paved[clampi(roundi(metres / Road.STEP), 0, road.paved.size() - 1)] == 1 else &"dirt"
	if land.is_on_track(position.x, position.z):
		return &"dirt"
	return &"rock" if land.valley.read(position.x, position.z).x > -3.0 else &"sand"


## How deep a wheel sinks in there: 0 firm to 1 axle-deep.
func softness(position: Vector3) -> float:
	var metres := road.nearest(position)
	var across := (road.at(metres).affine_inverse() * position).x
	return maxf(road.soft(metres, across), land.soft(position.x, position.z, absf(across)))


## What is loaded, for tests and measuring.
func loaded() -> Dictionary[StringName, int]:
	return {&"ground": _ground.squares(), &"solid": _solid.squares(), &"scenery": 0 if bare else _scenery.squares()}


func _process(delta: float) -> void:
	if land == null:
		return
	if not bare:
		_scenery.show_next()
	_since += delta
	if _since < OFTEN:
		return
	_since = 0.0
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_ground.look_from(camera.global_position)
		if not bare:
			_scenery.look_from(camera.global_position)
	if not _followed.is_empty():
		_solid.surround(_places())
		if not bare:
			_scenery.surround(_places(), T.solid_reach)


func _places() -> PackedVector3Array:
	var out := PackedVector3Array()
	for thing: Node3D in _followed:
		if thing.is_inside_tree():
			out.append(thing.global_position)
	return out
