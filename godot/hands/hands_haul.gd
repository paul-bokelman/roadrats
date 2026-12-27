class_name HandsHaul
extends RefCounted
## He has hold of a friend: he pulls him along, up to where he stands himself (onto the truck, too), and one who is out he
## holds up before him, to throw him aboard. One who floats he has by the legs, and tows him. Only
## the friend's own machine moves the friend; everybody knows who has whom.

var friend: Player = null

var _hands: Hands
var _tuning := Hands.TUNING


func _init(hands: Hands) -> void:
	_hands = hands


func pace() -> float:
	if friend == null:
		return 1.0
	return _tuning.haul_slow if friend.down else 0.8


## Where his hand is on him, in the world as drawn: at his chest, or on whichever end of him lies nearer.
func grip(eyes: Vector3) -> Vector3:
	if friend.floating:                     # (his shins)
		return friend.shown_transform() * (Vector3.UP * 0.22 * friend.size)
	var figure := HandsMotion.figure_of(friend)
	if figure != null:
		var body := figure.bones.skeleton.global_transform
		var chest := body * figure.bones.pose_of(FigureBones.CHEST).origin
		var hips := body * figure.bones.pose_of(FigureBones.PELVIS).origin
		var at := hips if friend.down and eyes.distance_to(hips) + 0.15 < eyes.distance_to(chest) else chest
		return at.move_toward(eyes, Figure.TUNING.girth.y * 0.8)
	return friend.shown_transform() * (Vector3.UP * friend.body_height() * 0.6)


func step(delta: float) -> void:
	if friend == null:
		return
	if not is_instance_valid(friend) or friend.seat != null or friend.place().origin.distance_to(_hands.player.place().origin) > _tuning.haul_breaks:
		if Net.is_host():
			Net.tell_all(_hands, &"has_friend", [null])
		elif not is_instance_valid(friend):
			friend = null
		return
	if _hands.player.floating and not friend.floating:
		if _hands.player.local != null:
			_be_held(delta)
	elif friend.local != null:
		_come_along(delta)


func _before_him() -> Vector3:
	var player := _hands.player
	return player.place().origin + player.frame().basis * (Basis(Vector3.UP, player.yaw) * Vector3.FORWARD) * _tuning.haul_arm


## On the friend's own machine.
func _come_along(delta: float) -> void:
	var player := _hands.player
	if friend.floating:                     # (by the legs: down to him, and along)
		_pull(friend, player, _before_him() + Vector3.UP * _tuning.haul_legs * player.size, delta)
		return
	var goes := friend.true_velocity() - player.true_velocity()
	if friend.down:
		var to := _before_him() + Vector3.UP * _tuning.haul_lift
		var hangs := to.y - friend.place().origin.y >= 0.05 or not friend.on_floor
		_pull(friend, player, to, delta, hangs)
		return
	var gap := player.place().origin - friend.place().origin
	var flat := Vector3(gap.x, 0.0, gap.z)  # (on his feet he comes only as far as he is pulled)
	var stretched := flat.length() - _tuning.haul_arm
	var want := goes
	if stretched > 0.0:
		var towards := flat.normalized()
		want += towards * maxf(0.0, minf(stretched * 7.0, _tuning.haul_speed) - goes.dot(towards))
	if gap.y > 0.35:
		want.y = maxf(want.y, 3.4)
	friend.pull((want - goes).limit_length(_tuning.haul_force * delta))


## On his own machine: he floats, and hangs on to somebody who doesn't, like a balloon.
func _be_held(delta: float) -> void:
	_pull(_hands.player, friend, friend.place().origin + Vector3.UP * _tuning.haul_tied * friend.size, delta)


## who comes to that place, as seen from `by`. hangs: his weight is held too.
func _pull(who: Player, by: Player, to: Vector3, delta: float, hangs := true) -> void:
	var goes := who.true_velocity() - by.true_velocity()
	var want := ((to - who.place().origin) * 8.0).limit_length(_tuning.haul_speed)
	if not hangs:
		want.y = goes.y
	var push := (want - goes).limit_length(_tuning.haul_force * delta)
	if who.down and not who.floating and want.y > goes.y - 0.5:
		push.y += who.tuning.gravity * delta
	who.pull(push)
