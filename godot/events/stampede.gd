class_name Stampede
extends RoadEvent
## A herd comes over the road and runs along it towards the rig, from edge to edge and wider: dust and a few strays first,
## then the mass, and a calf that is late. It flows round a rig that stands or crawls and never touches it; one that comes
## fast is not seen in time and is hit, cow by cow: a real blow where it lands, and a knock there (RoadEvent._knock), so
## what is bolted on at that corner comes off and the load's ropes feel it. Whoever is on the ground is run over.
## The cattle are no bodies: each machine runs the same herd, lets it step aside from the rig as it sees it, and pushes
## the rig if it is its own. The host knocks, and runs over the people.

const HIT_HIGH := 1.0                       ## metres over the ground
const COW_HALF := 0.5                       ## of its width
const SIDE_FACES := 1.37
const NEAR := 20.0                           ## metres from a ride's middle: farther off it can't matter to one of them
const FELT_EVERY := 1.2                     ## metres it runs until it feels for the ground again
const AGAIN := 0.7                          ## seconds
const FLOORS_IT := 5.5                      ## metres a second between them, and down it goes
const DOWN_FOR := 1.9                       ## seconds
const BACK_AT := 2.6                        ## metres a second that it goes back to its place in the herd
const SPARED := 2.5                         ## seconds that somebody isn't run over again
const DRIFTS_FROM := 2.5                    ## metres beside the road's middle: a rig farther out than this draws the herd over
const DRIFTS_NEAR := 170.0                  ## metres from the herd's middle: farther off it doesn't care
const LOOKS_EVERY := 0.2                    ## seconds between two looks at where the rig is

var herd: Herd
var centre := Vector3.ZERO                  ## the middle of the herd, and how fast it runs: for the sound
var pace := 0.0
var drift := 0.0                            ## metres that the whole herd has come off its way, towards the rig: this machine's own

var _look: StampedeLook
var _spared: Dictionary[int, float] = {}         ## seconds, by player
var _side := 1.0                            ## which of the road's sides its own "beside" is
var _wants := 0.0                           ## where it drifts to
var _looks := 0.0


## A ride as something in the way: its frame, half its width, and its ends.
class Block:
	var ride: Ride
	var at: Vector3
	var left: Vector3                        ## which way is its left, in the world
	var into: Transform3D
	var speed: Vector3                       ## in its own frame
	var half: float
	var back: float
	var front: float
	var wild := 0.0                          ## 0: slow enough that all of them get round it; 1: none does
	var hits := false                        ## it is fast enough to be hit at all


func _start(with_seed: int) -> void:
	herd = Herd.new(with_seed, desert.road, metres, T)
	centre = Vector3.ZERO
	drift = 0.0
	_wants = 0.0
	_looks = 0.0
	var across := desert.road.at(metres).basis.x
	_side = signf(herd.beside(herd.length * 0.5).dot(Vector2(across.x, across.z)) + 0.001)       # (in its middle it runs along the road)
	for i in herd.cattle.size():
		var cow := herd.cattle[i]
		var at := herd.place(cow, _metres(cow))
		cow.at = Vector3(at.x, desert.height(at.x, at.y), at.y)
		cow.ground = cow.at.y
		cow.ground_next = cow.ground
		cow.felt_at = _metres(cow) - FELT_EVERY * (i + 1) / herd.cattle.size()      # (not all in the same step)
		centre += cow.at / herd.cattle.size()
	pace = T.herd_pace
	if DisplayServer.get_name() != "headless":
		_look = StampedeLook.new()
		add_child(_look)
		_look.setup(herd)


func _stop() -> void:
	pace = 0.0
	if _look != null:
		_look.queue_free()
		_look = null
	herd = null


func _lasts() -> float:
	return herd.lasts(T.herd_pace) if herd != null else INF


func _metres(cow: Herd.Cow) -> float:
	return Herd.START + seconds * T.herd_pace - cow.lag - cow.lost


func _step(delta: float) -> void:
	var blocks: Array[Block] = []
	for ride: Ride in [truck, trailer]:
		if ride != null:
			blocks.append(_block(ride))
	_drift(delta)
	var sum := Vector3.ZERO
	for cow: Herd.Cow in herd.cattle:
		cow.spared -= delta
		if cow.tumbles > 0.0:
			_tumble(cow, delta)
		else:
			_run(cow, delta, blocks)
		sum += cow.at
	centre = sum / herd.cattle.size()
	if Net.is_host():
		_run_over(delta)


func _process(delta: float) -> void:
	if _look != null:
		_look.show_herd(delta)


## The herd comes for whoever comes: a rig that leaves the road to drive round it has it in front of it again.
func _drift(delta: float) -> void:
	_looks -= delta
	if _looks <= 0.0:
		_looks = LOOKS_EVERY
		_wants = 0.0
		if truck != null and truck.global_position.distance_squared_to(centre) < DRIFTS_NEAR * DRIFTS_NEAR:
			var road := desert.road.at(desert.road.nearest(truck.global_position))
			var out := (truck.global_position - road.origin).dot(road.basis.x)
			if absf(out) > DRIFTS_FROM:
				_wants = clampf(out * _side, -T.herd_drifts.y, T.herd_drifts.y)
	drift = move_toward(drift, _wants, T.herd_drifts.x * delta)


func _block(ride: Ride) -> Block:
	var out := Block.new()
	out.ride = ride
	out.at = ride.global_position
	out.left = ride.global_basis.x
	out.into = ride.global_transform.affine_inverse()
	out.speed = out.into.basis * ride.velocity
	out.half = SIDE_FACES
	out.back = ride.deck.outline.position.z
	out.front = ride.deck.outline.end.z
	var fast := Vector2(out.speed.x, out.speed.z).length()
	out.wild = smoothstep(T.minds_to, T.blind_from, fast)
	out.hits = fast > T.minds_to
	return out


func _run(cow: Herd.Cow, delta: float, blocks: Array[Block]) -> void:
	var along := _metres(cow)
	var home := herd.place(cow, along, drift)
	var next := herd.place(cow, along + 1.0, drift)
	var way := (next - home) * T.herd_pace
	var goes := Vector3(way.x, 0.0, way.y)
	var was := cow.at
	var at := Vector3(home.x + cow.aside.x, was.y, home.y + cow.aside.y)
	var is_dodging := false
	var is_near := false
	for block: Block in blocks:
		if block.at.distance_squared_to(at) >= NEAR * NEAR:
			continue
		is_near = true
		var steps := _dodge(cow, block, at, goes)
		if steps != Vector3.ZERO:
			is_dodging = true
			at += steps * delta
	if not is_dodging and cow.aside != Vector2.ZERO:
		var back := cow.aside.limit_length(BACK_AT * delta)
		at -= Vector3(back.x, 0.0, back.y)
	if is_near:
		for block: Block in blocks:
			at = _keep_out(cow, block, at, goes)
	cow.aside = Vector2(at.x - home.x, at.z - home.y)
	if along - cow.felt_at > FELT_EVERY or along < cow.felt_at:
		cow.felt_at = along
		cow.ground = at.y if cow.ground_next == 0.0 else cow.ground_next
		var ahead := goes * (FELT_EVERY / T.herd_pace)
		cow.ground_next = desert.height(at.x + ahead.x, at.z + ahead.z)
	at.y = lerpf(cow.ground, cow.ground_next, clampf((along - cow.felt_at) / FELT_EVERY, 0.0, 1.0))
	cow.goes = (at - was) / delta
	cow.at = at
	var flat := Vector2(cow.goes.x, cow.goes.z)
	if flat.length() > 1.0:
		cow.heading = lerp_angle(cow.heading, atan2(flat.x, flat.y), 1.0 - exp(-delta * 9.0))


## Which way it steps out of the way of a ride that it would run into soon: metres a second.
func _dodge(cow: Herd.Cow, block: Block, at: Vector3, goes: Vector3) -> Vector3:
	var seen := block.into * at
	if absf(seen.y) > 4.0:
		return Vector3.ZERO
	var half := block.half + COW_HALF * cow.size + cow.room
	var speed := block.into.basis * goes - block.speed
	var from := block.back - 1.2
	var to := block.front + 1.2
	if absf(seen.x) >= half:
		var closes := -speed.x * signf(seen.x)
		if closes < 0.5 or (absf(seen.x) - half) / closes > 0.5:
			return Vector3.ZERO
	var gap := maxf(seen.z - to, from - seen.z)          # (metres, not seconds: whoever races comes too suddenly)
	if gap > T.sees_ahead or (gap > 0.0 and speed.z * (seen.z - to) > 0.0):
		return Vector3.ZERO
	var side := signf(seen.x) if absf(seen.x) > 0.25 else signf(cow.lane + 0.01)
	var blind := minf(block.wild * 3.0, 1.0) if cow.is_stubborn else block.wild       # (the stubborn give up first)
	return block.left * side * T.steps_aside * lerpf(1.0, 0.08, blind)


## It never runs through a ride: it hits it.
func _keep_out(cow: Herd.Cow, block: Block, at: Vector3, goes: Vector3) -> Vector3:
	var seen := block.into * at
	var half := block.half + COW_HALF * cow.size
	var from := block.back - 0.9 * cow.size
	var to := block.front + 0.9 * cow.size
	if absf(seen.x) >= half or seen.z <= from or seen.z >= to or absf(seen.y) > 2.5:
		return at
	var side := half - absf(seen.x)
	var end := minf(seen.z - from, to - seen.z)
	var speed := block.into.basis * goes - block.speed
	var out := Vector3(signf(seen.x), 0.0, 0.0)
	if end < side or (end < 1.2 and absf(speed.z) > 3.0 and side > 0.3):
		out = Vector3(0.0, 0.0, 1.0 if to - seen.z < seen.z - from else -1.0)
	var closes := -speed.dot(out)
	if block.hits and closes > 1.2 and cow.spared <= 0.0:
		cow.spared = AGAIN
		_hit(cow, block, at, out, closes)
	return at + block.ride.global_basis * (out * (side if out.x != 0.0 else end))


func _hit(cow: Herd.Cow, block: Block, at: Vector3, out: Vector3, closes: float) -> void:
	var ride := block.ride
	var weighs := T.cow_mass * cow.size
	var push := minf(closes * weighs * ride.mass / (weighs + ride.mass), ride.mass * T.cow_slows)
	var way := ride.global_basis * out
	var seen := block.into * at
	var on_it := ride.global_transform * Vector3(clampf(seen.x, -block.half, block.half), HIT_HIGH, clampf(seen.z, block.back, block.front))
	if ride.synced.is_mine():
		ride.apply_impulse(-way * push, on_it - ride.global_position)
	_knock(ride, closes * weighs / (weighs + ride.mass), on_it)
	if closes > FLOORS_IT:
		cow.tumbles = DOWN_FOR
		var aside := signf((block.into * at).x + 0.01) * (3.0 + closes * 0.12)       # (out of the way, or it would be driven through)
		cow.flies = ride.velocity * 0.7 + way * 2.0 + ride.global_basis.x * aside + Vector3.UP * minf(1.5 + closes * 0.2, 6.0)
		cow.spins = Vector3.UP.cross(way) * minf(2.0 + closes * 0.3, 8.0)
		cow.rolled = Basis(Vector3.UP, cow.heading)
		DustPuff.burst(self, at, 0.8)


## Head over heels, and up again: it shakes its head and runs after the others.
func _tumble(cow: Herd.Cow, delta: float) -> void:
	cow.tumbles -= delta
	cow.lost += T.herd_pace * delta
	cow.flies.y -= 14.0 * delta
	cow.at += cow.flies * delta
	var ground := desert.height(cow.at.x, cow.at.z)
	if cow.at.y <= ground:
		cow.at.y = ground
		cow.flies = Vector3(cow.flies.x, absf(cow.flies.y) * 0.3 if cow.flies.y < -2.0 else 0.0, cow.flies.z) * (1.0 - minf(delta * 3.5, 1.0))
		cow.spins *= 1.0 - minf(delta * 5.0, 1.0)
	if cow.spins.length() > 0.05:
		cow.rolled = Basis(cow.spins.normalized(), cow.spins.length() * delta) * cow.rolled
	if cow.tumbles < 0.5:
		cow.rolled = cow.rolled.orthonormalized().slerp(Basis(Vector3.UP, cow.heading), 1.0 - exp(-delta * 10.0))
	if cow.tumbles <= 0.0:
		cow.felt_at = -INF
		cow.ground_next = cow.at.y
		var home := herd.place(cow, _metres(cow), drift)
		cow.aside = Vector2(cow.at.x - home.x, cow.at.z - home.y)


func _run_over(delta: float) -> void:
	for id: int in _spared.keys():
		_spared[id] -= delta
		if _spared[id] <= 0.0:
			_spared.erase(id)
	for player: Player in Player.everyone:
		if player.ride != null or player.seat != null or _spared.has(player.get_instance_id()):
			continue
		var there := player.global_position
		if there.distance_squared_to(centre) > 90.0 * 90.0:
			continue
		for cow: Herd.Cow in herd.cattle:
			if cow.tumbles > 0.0 or absf(there.y - cow.at.y) > 1.2:
				continue
			var ahead := Basis(Vector3.UP, cow.heading).inverse() * (there - cow.at)
			if absf(ahead.x) < COW_HALF * cow.size + 0.3 and absf(ahead.z) < 1.4 * cow.size:
				_spared[player.get_instance_id()] = SPARED
				var way := cow.goes.normalized() + Vector3.UP * 0.35 + Basis(Vector3.UP, cow.heading).x * signf(ahead.x) * 0.4
				Hits.strike(player, way.normalized() * T.tramples * (0.5 if cow.is_calf else 1.0), null)
				break
