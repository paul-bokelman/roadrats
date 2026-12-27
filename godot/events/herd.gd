class_name Herd
extends RefCounted
## Where the cattle run: a way over the land, onto the road, along it towards whoever comes, and off on the other side; and
## who runs where in it. All from the seed, so every machine has the same herd.

const START := 88.0                         ## metres along its way that the mass begins
const STEP := 2.0
const CALF := 0.56
const LANES: Array[float] = [0.0, -0.8, 0.35, 0.9, -0.35, 0.1, 0.7, -0.15]
const COATS: Array[int] = [0, 1, 0, 2]      ## rust, cream, rust, plum
## Metres along the road from the event's middle, and to the side it comes from.
const WAY: Array[Vector2] = [Vector2(98, 138), Vector2(82, 95), Vector2(64, 50), Vector2(46, 17), Vector2(28, 3), Vector2(0, 0), Vector2(-30, 0),
		Vector2(-52, -6), Vector2(-70, -24), Vector2(-92, -66), Vector2(-116, -120), Vector2(-140, -175)]

class Cow:
	var lag := 0.0                          ## metres behind the first of the mass
	var lane := 0.0                         ## metres beside the way
	var weaves := 0.0
	var size := 1.0
	var coat := 0
	var room := 0.4                         ## metres it likes to keep from what it runs round
	var is_calf := false
	var is_stubborn := false
	var aside := Vector2.ZERO               ## how far it has stepped out of its way: this machine's own
	var at := Vector3.ZERO                  ## in the world
	var goes := Vector3.ZERO                ## metres a second
	var heading := 0.0
	var tumbles := 0.0                      ## seconds left of its fall
	var flies := Vector3.ZERO
	var spins := Vector3.ZERO
	var rolled := Basis.IDENTITY
	var spared := 0.0                       ## seconds until it can hit something again
	var ground := 0.0
	var ground_next := 0.0
	var felt_at := -INF                     ## metres along its way that the ground was felt last

var cattle: Array[Cow] = []
var length := 0.0

var _curve := Curve2D.new()


func _init(with_seed: int, road: Road, metres: float, tuning: EventsTuning) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = with_seed
	var side := 1.0 if dice.randf() < 0.5 else -1.0
	var points := PackedVector2Array()
	for point: Vector2 in WAY:
		var there := road.at(metres + point.x)
		var out := there.basis.x * point.y * side
		points.append(Vector2(there.origin.x + out.x, there.origin.z + out.z))
	for i in points.size():
		var bend := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		_curve.add_point(points[i], -bend, bend)
	_curve.bake_interval = 1.0
	length = _curve.get_baked_length()
	var many := tuning.strays + tuning.cattle + 1
	for i in many:
		var cow := Cow.new()
		cow.lane = dice.randf_range(-1.0, 1.0) * tuning.herd_wide
		if i < tuning.strays:
			cow.lag = -22.0 - i * 9.0 + dice.randf_range(-2.0, 2.0)
			cow.lane *= 0.5
		elif i < many - 1:
			var share := (i - tuning.strays + dice.randf_range(-0.4, 0.4)) / tuning.cattle
			cow.lag = maxf(share, 0.0) * tuning.herd_long
			cow.lane = LANES[i % LANES.size()] * tuning.herd_wide + dice.randf_range(-0.6, 0.6)
		else:
			cow.lag = tuning.herd_long + 26.0        # (the smallest comes last, all alone)
			cow.lane = 0.6
			cow.is_calf = true
		cow.weaves = dice.randf_range(0.0, TAU)
		cow.is_calf = cow.is_calf or i % 11 == 10
		cow.size = dice.randf_range(0.94, 1.08) * (CALF if cow.is_calf else 1.0)
		cow.coat = COATS[i % COATS.size()]
		cow.room = 0.35 + 2.4 * pow(dice.randf(), 1.5)
		cow.is_stubborn = dice.randf() < tuning.stubborn and not cow.is_calf
		cattle.append(cow)


## Seconds until the last of them is gone.
func lasts(pace: float) -> float:
	return (length - START + cattle[-1].lag) / pace


## Where the way is after so many metres, and which way it goes there.
func way(metres: float) -> Vector2:
	return _curve.sample_baked(clampf(metres, 0.0, length))


## Where one of them would run, were nothing in its way. metres: along the way.
func place(cow: Cow, metres: float) -> Vector2:
	var here := way(metres)
	var ahead := (way(metres + 1.5) - way(metres - 1.5)).normalized()
	return here + ahead.orthogonal() * (cow.lane + 0.7 * sin(cow.weaves + metres * 0.07))
