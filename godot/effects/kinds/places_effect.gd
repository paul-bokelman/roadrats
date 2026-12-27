class_name PlacesEffect
extends Effect
## He swells, and then he and somebody near him are in each other's place: whoever dozed on the planks has the wheel, and he is on
## the planks. Or it is the tiger, and he is in the cage. The host picks who, once.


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


var _done := false


func begin(since: float) -> void:
	super(since)
	_done = since > TUNING.places_after


func step(delta: float) -> void:
	super(delta)
	if _done or wanted <= 0.0 or age < TUNING.places_after:
		return
	_done = true
	if Net.is_host():
		_swap()


func show(body: Bends.Body) -> void:
	var part := 1.0 - (TUNING.places_after - age) / TUNING.places_warns
	if not _done and part > 0.0:
		body.taller += part * TUNING.places_swells * sin(part * part * 30.0)


# --- The host ------------------------------------------------------------------------------------------------------------------

func _swap() -> void:
	var near: Array[Node3D] = []
	for friend: Player in effects.others(player):
		if not friend.ghost and _is_near(friend) and not (friend.down and player.seat != null):
			near.append(friend)
	var tiger := effects.tiger()
	if tiger != null and _is_near(tiger) and tiger.act != Tiger.Act.MAUL:
		near.append(tiger)
	if near.is_empty() or player.ghost:
		Net.tell_all(effects, &"hear_places", [player, null])
		return
	var one := near[floori(chance(&"places", roundi(effects.now() * 10.0)) * near.size())]
	var mine := Spot.of(player)
	var its := _with_friend(one as Player) if one is Player else _with_tiger(one as Tiger)
	Net.tell_all(effects, &"hear_places", [player, one, mine.ride, mine.at, its.ride, its.at])


func _is_near(one: Node3D) -> bool:
	return one.global_position.distance_to(player.global_position) < TUNING.places_reach


## Returns where the other was.
func _with_friend(friend: Player) -> Spot:
	var mine := Spot.of(player)
	var his := Spot.of(friend)
	his.take(player)
	mine.take(friend)
	his.sit(player)
	mine.sit(friend)
	return his


## Its cage stays shut: whoever sits in there now has to be let out.
func _with_tiger(tiger: Tiger) -> Spot:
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
		return its
	if tiger.inside:
		effects.move_tiger(false)
	var at := Transform3D(Basis(Vector3.UP, mine.yaw), mine.at)
	if mine.seat != null:                 # (it has no use for a cab: on the planks behind him)
		at = Transform3D(Basis.IDENTITY, Vector3(0.0, mine.ride.deck_height, TUNING.places_planks))
	if mine.ride != null:
		tiger.put_on(mine.ride, at)
	else:
		tiger.put_at(at)
	return its
