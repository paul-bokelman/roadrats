class_name RoadDriver
extends Node
## Drives the truck along a run's road by itself, with its own controls: for films and for checking that a road can be
## driven, alone or with the trailer. Careful before bends and over the bridge, and it writes down how it went.

const BRAKES := 3.6
const OVER_IT := 4.5                      ## metres a second over the bridge
const SEES := 150.0                       ## metres ahead

var top := 22.0
var sideways := 4.2                       ## how hard it corners (metres per second per second)
var wanders := 0.0                        ## metres to each side: somebody who doesn't keep to the middle
var along := 0.0
var strayed := 0.0                        ## the farthest it came from the centre line
var strayed_at := 0.0
var lightest := 1.0                       ## how much of its weight was left on its wheels at the lightest moment
var tipped := false
var stuck := false                        ## it stood for ten seconds with its foot down
var hardest: Dictionary[StringName, float] = {}                ## by the kind of trouble: the hardest knock it took there (metres a second lost)
var times: Dictionary[RoadStretch.Kind, float] = {}
var out_there: Dictionary[RoadStretch.Kind, Vector2] = {}      ## how far from the centre line a wheel of the trailer went, and where
var folded: Dictionary[RoadStretch.Kind, Vector2] = {}         ## the sharpest angle between the two (degrees), and where
var touched: Dictionary[String, float] = {}                    ## what either of them ran into, and where first

var _truck: Truck
var _trailer: Trailer
var _axles := 4.0                         ## from the front wheels to the rear ones
var _road: Road
var _ravine: RoadSlot
var _controls := TruckControls.new()
var _fell := 0.0
var _stood := 0.0
var _beside := 0.0


func setup(truck: Truck, trailer: Trailer, road: Road, from: float) -> void:
	_truck = truck
	_trailer = trailer
	_axles = absf(truck.wheel_middles[0].z - truck.wheel_middles[-1].z)
	_road = road
	_ravine = road.slot(&"ravine")
	along = from
	var place := road.at(from)
	truck.put_at(Transform3D(Basis.looking_at(place.basis.z, Vector3.UP), place.origin + Vector3.UP * 0.1))   # (its nose is +Z)
	truck.script_controls = _controls
	truck.crashed.connect(knocked)
	if trailer != null:
		trailer.put_behind(truck)
	for one: RigidBody3D in [truck, trailer]:
		if one != null:
			one.contact_monitor = true
			one.max_contacts_reported = 8
			one.body_entered.connect(_on_touched.bind(one))


func _physics_process(delta: float) -> void:
	var speed := _truck.forward_speed()
	along = _road.nearest(_truck.global_position)
	var on := _road.at(along).origin - _truck.global_position
	var out := Vector2(on.x, on.z).length()
	if out - absf(_beside) > strayed:
		strayed = out - absf(_beside)
		strayed_at = along
	_stood = _stood + delta if absf(speed) < 0.4 and _controls.go > 0.3 else 0.0
	stuck = stuck or _stood > 10.0
	tipped = tipped or _truck.is_tipped()
	if _trailer != null:
		_watch_trailer()
	var falls := _truck.linear_velocity.y
	lightest = minf(lightest, 1.0 + lerpf(0.0, (falls - _fell) / delta / 14.0, 1.0) if along > 60.0 else 1.0)
	_fell = falls
	var kind := _road.kind_at(along)
	times[kind] = times.get(kind, 0.0) + delta
	var ahead := along + clampf(speed * 0.55, 6.0, 15.0)
	var aim := _road.at(ahead)
	var beside := wanders * sin(along * TAU / 95.0) * smoothstep(20.0, 60.0, absf(along - _ravine.metres)) if wanders != 0.0 else 0.0
	# round what lies on the road, or what is missing from it
	for trouble: RoadTrouble in _road.troubles():
		if not trouble.way.is_empty() and ahead > trouble.from - 30.0 and ahead < trouble.to + 30.0:
			beside = trouble.way_at(ahead)
	_beside = beside
	var to := _truck.global_transform.affine_inverse() * (aim.origin + aim.basis.x * beside)
	_controls.steer = clampf(atan2(2.0 * _axles * -to.x, Vector2(to.x, to.z).length_squared()) / _truck.drive.most_angle(speed), -1.0, 1.0)
	if along > _road.length - 60.0:
		_controls.go = -1.0 if speed > 0.6 else 0.0
		_controls.handbrake = speed <= 0.6
		return
	var off := _may_go() - speed
	_controls.go = 0.0 if off < 0.0 and off > -0.4 else clampf(off * 0.8, -BRAKES / _truck.tuning.brake, 1.0)


func _watch_trailer() -> void:
	tipped = tipped or _trailer.is_tipped()
	var kind := _road.kind_at(along)
	for wheel: Vector3 in _trailer.wheel_middles:
		var place := _trailer.global_transform * (wheel + Vector3(signf(wheel.x) * 0.12, 0.0, 0.0))
		var out := _road.distance(place)
		if out > (out_there.get(kind, Vector2.ZERO) as Vector2).x:
			out_there[kind] = Vector2(out, along)
	var ahead := _truck.global_basis.z
	var behind := _trailer.global_basis.z
	var fold := absf(rad_to_deg(Vector2(ahead.x, ahead.z).angle_to(Vector2(behind.x, behind.z))))
	if fold > (folded.get(kind, Vector2.ZERO) as Vector2).x:
		folded[kind] = Vector2(fold, along)


## A knock taken on bad road is written down by its kind (the truck says how hard: Ride.crashed).
func knocked(speed_lost: float) -> void:
	var trouble := _road.trouble_at(along)
	if trouble != null:
		hardest[trouble.kind] = maxf(hardest.get(trouble.kind, 0.0), speed_lost)


func _on_touched(what: Node, who: Node) -> void:
	var name_of := "%s: %s/%s" % [who.name, what.get_parent().name, what.name]
	if not touched.has(name_of):
		touched[name_of] = along


func is_there() -> bool:
	return along > _road.length - 62.0 and _truck.forward_speed() < 0.7


## As fast as the bends ahead, the hilltops and the bridge allow.
func _may_go() -> float:
	var most := top
	var metres := 0.0
	while metres < SEES and along + metres < _road.length - 6.0:
		var i := int((along + metres) / Road.STEP)
		var bend := absf(_road.headings[i + 2] - _road.headings[i]) / (2.0 * Road.STEP)
		var room := 2.0 * BRAKES * 0.85 * metres
		if bend > 0.001:
			most = minf(most, sqrt(sideways / bend + room))
		var trouble := _road.trouble_at(along + metres)
		if trouble != null:
			most = minf(most, sqrt(trouble.speed() * trouble.speed() + room))
		if absf(along + metres - _ravine.metres) < _ravine.size.y * 0.5:
			most = minf(most, sqrt(OVER_IT * OVER_IT + maxf(room - 2.0 * BRAKES * 0.85 * 20.0, 0.0)))      # (braked before the gate)
		metres += 8.0
	return most
