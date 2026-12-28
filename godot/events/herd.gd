class_name Herd
extends RefCounted
## Where the cattle run: a way over the land, onto the road, along it towards whoever comes, and off on the other side; and
## who runs where in it. All from the seed, so every machine has the same herd.

const START := 88.0                         ## metres along its way that the mass begins
const STEP := 2.0
const CELLS := 4                            ## a metre: how finely its way is written down
const CALF := 0.56
const LANES := 11                           ## across its width: they fill it from edge to edge, in no order
const COATS: Array[int] = [0, 1, 0, 2]      ## rust, cream, rust, plum
## Metres along the road from the event's middle, and to the side it comes from.
## (On the road for 150 m: whoever stops when he sees them has them all come past him.)
const WAY: Array[Vector2] = [Vector2(122, 132), Vector2(112, 96), Vector2(98, 62), Vector2(82, 30), Vector2(64, 9), Vector2(46, 0), Vector2(10, 0), Vector2(-30, 0),
		Vector2(-70, 0), Vector2(-104, 0), Vector2(-122, -10), Vector2(-138, -34), Vector2(-156, -76), Vector2(-176, -126)]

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
	var lost := 0.0                         ## metres that it fell behind while it lay there
	var ground := 0.0
	var ground_next := 0.0
	var felt_at := -INF                     ## metres along its way that the ground was felt last

var cattle: Array[Cow] = []
var length := 0.0

## Its way, a sample every 1 / CELLS metres: where it is, and which way is beside it. (Asked for 64 times a step.)
var _places := PackedVector2Array()
var _beside := PackedVector2Array()


func _init(with_seed: int, road: Road, metres: float, tuning: EventsTuning) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = with_seed
	var side := 1.0 if dice.randf() < 0.5 else -1.0
	var points := PackedVector2Array()
	var curve := Curve2D.new()
	for point: Vector2 in WAY:
		var there := road.at(metres + point.x)
		var out := there.basis.x * point.y * side
		points.append(Vector2(there.origin.x + out.x, there.origin.z + out.z))
	for i in points.size():
		var bend := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		curve.add_point(points[i], -bend, bend)
	curve.bake_interval = 1.0
	length = curve.get_baked_length()
	for i in ceili(length * CELLS) + 2:
		var along := float(i) / CELLS
		_places.append(curve.sample_baked(minf(along, length)))
		_beside.append((curve.sample_baked(clampf(along + 1.5, 0.0, length)) - curve.sample_baked(clampf(along - 1.5, 0.0, length))).normalized().orthogonal())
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
			cow.lane = (float((i - tuning.strays) * 4 % LANES) / (LANES - 1) * 2.0 - 1.0) * tuning.herd_wide + dice.randf_range(-0.5, 0.5)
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


## Where one of them would run, were nothing in its way. metres: along the way; aside: how far the whole herd has drifted.
func place(cow: Cow, metres: float, aside := 0.0) -> Vector2:
	var exact := clampf(metres, 0.0, length) * CELLS
	var i := int(exact)
	var part := exact - i
	return _places[i].lerp(_places[i + 1], part) + _beside[i].lerp(_beside[i + 1], part) * (cow.lane + aside + 0.7 * sin(cow.weaves + metres * 0.07))


## Which way is beside its way there (the side that lanes and drift count towards).
func beside(metres: float) -> Vector2:
	return _beside[int(clampf(metres, 0.0, length) * CELLS)]
