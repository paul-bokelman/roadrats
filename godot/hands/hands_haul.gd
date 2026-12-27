class_name HandsHaul
extends RefCounted
## He has hold of a friend: he pulls him along, up to where he stands himself (onto the truck, too), and one who is out he
## holds up before him, to throw him aboard. Only the friend's own machine moves the friend; everybody knows who has whom.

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
	if friend.local != null:
		_come_along(delta)


## On the friend's own machine.
func _come_along(delta: float) -> void:
	var player := _hands.player
	var up := Vector3.UP * (_tuning.haul_lift if friend.down else 0.0)
	var way := player.frame().basis * (Basis(Vector3.UP, player.yaw) * Vector3.FORWARD)
	var to := player.place().origin + way * _tuning.haul_arm + up - friend.place().origin
	var goes := friend.true_velocity() - player.true_velocity()
	var want := (to * 8.0).limit_length(_tuning.haul_speed)
	if not friend.down:                     # (on his feet he comes only as far as he is pulled)
		var gap := player.place().origin - friend.place().origin
		var flat := Vector3(gap.x, 0.0, gap.z)
		var stretched := flat.length() - _tuning.haul_arm
		want = goes
		if stretched > 0.0:
			var towards := flat.normalized()
			want += towards * maxf(0.0, minf(stretched * 7.0, _tuning.haul_speed) - goes.dot(towards))
		if gap.y > 0.35:
			want.y = maxf(want.y, 3.4)
	elif to.y < 0.05 and friend.on_floor:
		want.y = goes.y
	var push := (want - goes).limit_length(_tuning.haul_force * delta)
	if friend.down:
		push.y += friend.tuning.gravity * delta if want.y > goes.y - 0.5 else 0.0
	friend.velocity += friend.frame().basis.inverse() * push
	if push.y > 0.0:
		friend.on_floor = false
