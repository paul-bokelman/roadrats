class_name PlacesEffect
extends Effect
## Every now and then he and somebody near him are in each other's place: whoever was asleep on the planks has the wheel, and he
## lies on the planks. Or it is the tiger, and he is in the cage. The host picks who; everybody sees him swell just before.

const BLINK := 0.4                  ## seconds until he sees where he is


## Where somebody is, to put another there.
class Spot:
	var ride: Ride
	var at: Vector3                 ## seen from that, like the rest
	var yaw: float
	var speed: Vector3
	var seat: Seat = null

	static func of(who: Player) -> Spot:
		var spot := Spot.new()
		spot.ride = who.ride
		spot.at = who.in_frame().origin
		spot.yaw = who.yaw
		spot.speed = who.velocity if who.seat == null else Vector3.ZERO
		spot.seat = who.seat
		return spot

	func take(who: Player) -> void:
		who.move_to(ride, at, yaw, speed)

	## Only once both have left theirs.
	func sit(who: Player) -> void:
		if seat != null:
			seat.door.use(who)


var _done := 0                      ## swaps so far


func begin(since: float) -> void:
	super(since)
	_done = _due()


func step(delta: float) -> void:
	super(delta)
	if wanted <= 0.0 or _due() <= _done:
		return
	_done = _due()
	Audio.play(&"pill_swapped_on", player.global_position)
	if Net.is_host():
		_swap()


func _due() -> int:
	return clampi(floori((age - TUNING.places_first) / TUNING.places_every) + 1, 0, TUNING.places_times)


func _next() -> float:
	return TUNING.places_first + _done * TUNING.places_every if _done < TUNING.places_times and wanted > 0.0 else INF


func show(body: Bends.Body) -> void:
	var left := _next() - age
	if left < TUNING.places_warns:
		var part := 1.0 - maxf(left, 0.0) / TUNING.places_warns
		body.taller += part * TUNING.places_swells * sin(part * part * 30.0)


func see(view: Bends.View, _delta: float) -> void:
	var ago := age - (_next() - TUNING.places_every) if _next() < INF else age - TUNING.places_first - (_done - 1) * TUNING.places_every
	if _done > 0 and ago < BLINK:
		view.lids = maxf(view.lids, 1.0 - ago / BLINK)


# --- The host ------------------------------------------------------------------------------------------------------------------

func _swap() -> void:
	var near: Array[Node3D] = []
	for friend: Player in effects.others(player):
		if not friend.ghost and _is_near(friend) and not (friend.down and player.seat != null):
			near.append(friend)
	var tiger := effects.tiger()
	if tiger != null and _is_near(tiger) and not tiger.is_busy():
		near.append(tiger)
	if near.is_empty() or player.ghost:
		return
	var one := near[floori(chance(&"places", roundi(effects.now() * 10.0)) * near.size())]
	if one is Player:
		_with_friend(one as Player)
	else:
		_with_tiger(one as Tiger)


func _is_near(one: Node3D) -> bool:
	return one.global_position.distance_to(player.global_position) < TUNING.places_reach


func _with_friend(friend: Player) -> void:
	var mine := Spot.of(player)
	var his := Spot.of(friend)
	his.take(player)
	mine.take(friend)
	his.sit(player)
	mine.sit(friend)


## Its cage stays shut: whoever sits in there now has to be let out.
func _with_tiger(tiger: Tiger) -> void:
	var mine := Spot.of(player)
	var was_caged := tiger.cage.holds(player.global_position)
	var its := Spot.new()
	its.yaw = player.yaw
	its.ride = tiger.cage.ride if tiger.inside else tiger.ride
	var there := tiger.frame().origin if tiger.inside else tiger.global_position
	its.at = its.ride.global_transform.affine_inverse() * there if its.ride != null else there
	its.take(player)
	if was_caged:
		tiger.put_in_cage()
		effects.move_tiger(true)
		return
	if tiger.inside:
		tiger.change_cage(false)
		effects.move_tiger(false)
	var at := Transform3D(Basis(Vector3.UP, mine.yaw), mine.at)
	if mine.seat != null:                 # (it has no use for a cab: on the planks behind him)
		at = Transform3D(Basis.IDENTITY, Vector3(0.0, mine.ride.deck_height, TUNING.places_planks))
	if mine.ride != null:
		tiger.put_on(mine.ride, at)
	else:
		tiger.put_at(at)
