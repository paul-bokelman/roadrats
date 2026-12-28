class_name HandsHaul
extends RefCounted
## He has hold of a friend: he pulls him along, up to where he stands himself (onto the truck, too), and one who is out he
## holds up before him, to throw him aboard. One who floats he has by the legs, and tows him. Only
## the friend's own machine moves the friend; everybody knows who has whom.

## What he takes hold of, and how much farther than it is each counts: rather his trunk than an ankle.
const PARTS: Dictionary[int, float] = {
	FigureBones.CHEST: 0.0, FigureBones.PELVIS: 0.0, FigureBones.HEAD: 0.1,
	FigureBones.HAND_L: 0.2, FigureBones.HAND_L + FigureBones.ARM: 0.2, FigureBones.SHIN_L: 0.15, FigureBones.SHIN_R: 0.15,
}
const CHANGES := 0.3                ## metres nearer another one has to be before he lets go of this one for it

const ANKLE := 0.13                 ## metres across

var friend: Player = null:
	set(value):
		friend = value
		_leg = -1

var _part: int = FigureBones.CHEST  ## of him, that his hands are on
var _leg := -1                      ## the ankle he caught him by, as he floats: he keeps to it
var _hands: Hands
var _tuning := Hands.TUNING


func _init(hands: Hands) -> void:
	_hands = hands


## Host: whoever has hold of him loses him.
static func lose(friend: Player) -> void:
	for other: Player in Player.everyone:
		var hands := Hands.of(other)
		if hands != null and hands.haul.friend == friend:
			Net.tell_all(hands, &"has_friend", [null])


func pace() -> float:
	if friend == null:
		return 1.0
	return _tuning.haul_slow if friend.down else (0.8 if not friend.can_be_carried() else 0.9)


## Where his hands are on him, in the world as drawn: at his chest; on one who is out, on whatever of him lies nearest.
func grip(eyes: Vector3) -> Vector3:
	var figure := HandsMotion.figure_of(friend)
	if figure == null:
		return friend.shown_transform() * (Vector3.UP * friend.body_height() * 0.6)
	if friend.floating:
		if _leg < 0:
			_leg = 0 if eyes.distance_to(figure.ankle(Figure.Hand.LEFT)) < eyes.distance_to(figure.ankle(Figure.Hand.RIGHT)) else 1
		return figure.ankle(_leg as Figure.Hand).move_toward(eyes, ANKLE * 0.5 * friend.size)
	_leg = -1
	if not friend.down:
		_part = FigureBones.CHEST
	else:
		var least := eyes.distance_to(_place_of(figure, _part)) - CHANGES
		for part: int in PARTS:
			var far := eyes.distance_to(_place_of(figure, part)) + PARTS[part]
			if far < least:
				least = far
				_part = part
	return _place_of(figure, _part).move_toward(eyes, _thick() * friend.size)


## How far each hand is from the middle of what they have hold of.
func apart() -> float:
	if not friend.can_be_carried():
		return 0.0
	return 0.17 * friend.size if _is_trunk() else 0.05


func _thick() -> float:
	return Figure.TUNING.girth.y * 0.8 if _is_trunk() else 0.07


func _is_trunk() -> bool:
	return _part in [FigureBones.CHEST, FigureBones.PELVIS, FigureBones.HEAD]


func _place_of(figure: Figure, part: int) -> Vector3:
	return figure.bones.skeleton.global_transform * figure.bones.pose_of(part).origin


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
	if friend.can_be_carried():             # (out, or so small that one picks him up)
		var to := _held_up() if friend.down else _before_him() + Vector3.UP * _tuning.haul_small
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


## Where he holds one who is out: lower if there is no room for him so high (in under something low).
func _held_up() -> Vector3:
	var back := friend.frame().basis.inverse()
	for lift: float in [_tuning.haul_lift, _tuning.haul_under]:
		var to := _before_him() + Vector3.UP * lift
		var feet := friend.mover.global_position + back * (to - friend.place().origin)
		if friend.local.sizing.fits(feet, friend.size, false, 1.0, Layers.THINGS):      # (a loose thing may be in the way)
			return to
	return _before_him() + Vector3.UP * _tuning.haul_lift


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
	if hangs and not who.floating and want.y > goes.y - 0.5:
		push.y += who.tuning.gravity * delta
	who.pull(push)
