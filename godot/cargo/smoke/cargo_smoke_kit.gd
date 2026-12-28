extends SmokeTest
## What the two copies of cargo_smoke.gd share: who and what is there, standing and looking, and saying what a copy sees so that
## the other can say whether he sees the same.

const CLOSE := 0.05                 ## metres: the statue, at rest
const LIES := 0.3                   ## metres: what has fallen and lies still
const ROPE := &"rope"

var lab: ThingsLab
var statue: Statue
var cargo: Cargo
var lashing: Lashing
var trailer: Trailer
var me: Player
var friend: Player
var wants := PlayerIntent.new()

var _role := option("role")
var _events: Array[String] = []
var _part := ""
var _agreed: Dictionary[String, String] = {}    ## host: what the client answered, "" when he sees the same
var _seen_loose: Array = []         ## client: every looseness each rope had, in order
var _let_go: Array = []             ## client: [rope, by]
var _worst := 0.0                   ## client: how far his statue was from the host's when they agreed, at most
var _worst_lying := 0.0             ## and what lay about


func part(called: String) -> void:
	_part = called


func _tell(called: String) -> void:
	Net.tell_all(self, &"part", [called])


func _comes(called: String, at_most := 60.0) -> bool:
	return await until(func() -> bool: return _part == called, at_most)


func _other() -> Player:
	for player: Player in Player.everyone:
		if player != me:
			return player
	return null


## from: seen from the trailer, on the ground.
func _stand(from: Vector3) -> void:
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * from))


func _look_at(at: Vector3) -> void:
	var way := (at - me.eyes()).normalized()
	me.yaw = atan2(-way.x, -way.z) - (me.frame().basis.get_euler().y if me.ride != null else 0.0)
	me.pitch = asin(way.y)


func _ropes_lying() -> Array[Thing]:
	var out: Array[Thing] = []
	for thing: Thing in Thing.all:
		if thing.kind == ROPE and not thing.is_queued_for_deletion() and thing.visible:
			out.append(thing)
	return out


## The rope that is on, or -1.
func _rope_on() -> int:
	for i in lashing.room():
		if lashing.looseness(i) != Lashing.NONE:
			return i
	return -1


# --- What a copy sees, and whether the other sees the same ---------------------------------------------------------------------

## Ropes, how loose each, what the statue rides on, where and which way up, the pieces off, and every rope and piece that lies about:
## names, what they ride on, where.
func _view() -> Array:
	var loose: Array = []
	for i in lashing.room():
		loose.append(lashing.looseness(i))
	var off: Array = statue.pieces_off.map(func(piece: StringName) -> String: return String(piece))
	off.sort()
	var names: Array = []
	var rides: Array = []
	var places: Array = []
	for thing: Thing in Thing.all:
		if thing == statue or thing.is_queued_for_deletion() or not (thing.kind == ROPE or thing.kind in Statue.PIECES):
			continue
		names.append(String(thing.name))
		rides.append(thing.ride.number if thing.ride != null else 0)
		places.append(thing.in_frame().origin if thing.held_by == null else Vector3.INF)
	return [lashing.count(), loose, statue.ride.number if statue.ride != null else 0, statue.in_frame().origin, statue.in_frame().basis.y.normalized(), off, names, rides, places, statue.global_position]


## "" if this copy sees what the other has; else what differs. close: metres for the statue.
func _differs(his: Array, close: float) -> String:
	var mine := _view()
	if mine[0] != his[0]:
		return "ropes: %d here, %d there" % [mine[0], his[0]]
	for i in (his[1] as Array).size():
		if not is_equal_approx(mine[1][i] as float, his[1][i] as float):
			return "rope %d is %.2f loose here, %.2f there" % [i, mine[1][i], his[1][i]]
	if mine[2] != his[2]:
		return "the statue rides on %d here, %d there" % [mine[2], his[2]]
	var apart := (mine[3] as Vector3).distance_to(his[3] as Vector3)
	if apart > close:
		return "the statue is %.3f m from where it is there" % apart
	if statue.ride == null and (mine[9] as Vector3).distance_to(his[9] as Vector3) > close:      # (the node itself: what everybody else asks)
		return "the statue's node is %.3f m from where it is there (its body %.3f m; awake: %s)" % [(mine[9] as Vector3).distance_to(his[9] as Vector3), apart, statue.is_physics_processing()]
	if (mine[4] as Vector3).dot(his[4] as Vector3) < 0.995:
		return "the statue leans another way: up is %s here, %s there" % [mine[4], his[4]]
	if mine[5] != his[5]:
		return "pieces off: %s here, %s there" % [mine[5], his[5]]
	for piece: StringName in statue.pieces_off:
		var shown := statue.look.find_child(Statue.PARTS[piece], true, false) as Node3D
		if shown == null or shown.visible or not statue._shape_of(piece).disabled:
			return "%s is off but still shown or solid" % piece
	for i in (his[6] as Array).size():
		var at := (mine[6] as Array).find(his[6][i])
		if at < 0:
			return "%s isn't here" % his[6][i]
		if mine[7][at] != his[7][i]:
			return "%s rides on %d here, %d there" % [his[6][i], mine[7][at], his[7][i]]
		if (his[8][i] as Vector3).is_finite() and (mine[8][at] as Vector3).is_finite() and (mine[8][at] as Vector3).distance_to(his[8][i] as Vector3) > LIES:
			return "%s lies %.2f m from where it lies there" % [his[6][i], (mine[8][at] as Vector3).distance_to(his[8][i] as Vector3)]
	if (mine[6] as Array).size() != (his[6] as Array).size():
		return "%d ropes and pieces lie about here, %d there" % [(mine[6] as Array).size(), (his[6] as Array).size()]
	return ""


## Host: says what it has, and waits until the client sees the same.
func _agree(what: String, close: float) -> void:
	await pause(0.5)
	Net.tell(friend.authority, self, &"compare", [what, _view(), close])
	var answered := await until(func() -> bool: return _agreed.has(what), 40.0)
	check(answered and _agreed[what] == "", "%s: he sees what I have%s" % [what, "" if not answered or _agreed[what] == "" else " (NO: %s)" % _agreed[what]])


## Client: the host has this. It may take a moment to get here.
func compare(what: String, his: Array, close: float) -> void:
	var same := await until(func() -> bool: return _differs(his, close) == "", 15.0)
	var differs := _differs(his, close)
	if same:
		_worst = maxf(_worst, (_view()[3] as Vector3).distance_to(his[3] as Vector3))
		for i in (his[6] as Array).size():
			var at := (_view()[6] as Array).find(his[6][i])
			if (his[8][i] as Vector3).is_finite() and (_view()[8][at] as Vector3).is_finite():
				_worst_lying = maxf(_worst_lying, (_view()[8][at] as Vector3).distance_to(his[8][i] as Vector3))
	Net.ask_host(self, &"ask_compared", [what, differs])
	await pause(0.3)
	check(same, "%s: I see what the host has%s" % [what, "" if same else " (NO: %s)" % differs])


func ask_compared(what: String, differs: String) -> void:
	_agreed[what] = differs
