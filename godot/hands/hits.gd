class_name Hits
## The one call for anything that hits anything: Hits.strike(target, impulse, by). On the host.
## A blow is kilos times metres a second. What it does to a person depends only on how hard it is: a little one makes him
## stagger, from HandsTuning.hit_floors on he is out, and the harder it is the longer.
## To compare: a full punch is 62, a rock thrown hard 35, a hay bale 100.

const TUNING: HandsTuning = preload("res://hands/hands_tuning.tres")


## target: a player, a thing, or whatever has a Punchable (or a part of one of these). impulse: in the world.
## Returns how many seconds a player is out; 0: he still stands, or it isn't one.
static func strike(target: Node, impulse: Vector3, by: Node = null) -> float:
	if not Net.is_host() or target == null or not impulse.is_finite() or impulse.is_zero_approx():
		return 0.0
	var player := target as Player if target is Player else Player.of(target)
	if player != null:
		return _strike_player(player, impulse, by as Player)
	var thing := target as Thing if target is Thing else Thing.of_node(target)
	if thing != null:
		thing.knock(impulse, by as Player)
		return 0.0
	var other := Component.of(target, Punchable) as Punchable
	if other != null and other.enabled:
		other.punch(by, impulse.normalized() * clampf(impulse.length() / TUNING.punch_blow, 0.1, 1.0) * 2.0)
	return 0.0


static func floors(blow: float) -> bool:
	return blow >= TUNING.hit_floors


## How long such a blow keeps somebody down.
static func seconds(blow: float) -> float:
	return lerpf(TUNING.down_least, TUNING.down_most, clampf(inverse_lerp(TUNING.hit_floors, TUNING.hit_most, blow), 0.0, 1.0))


static func _strike_player(player: Player, impulse: Vector3, by: Player) -> float:
	var blow := impulse.length()
	var way := impulse / blow
	var hands := Hands.of(player)
	if player.seat != null and not floors(blow):
		return 0.0
	if blow > TUNING.bonk_from:             # (being knocked about takes it out of him)
		player.tire(minf(blow * player.tuning.blow_tires, player.tuning.blow_tires_most))
	if not floors(blow):
		if blow > TUNING.bonk_from and hands != null:
			Net.tell_all(hands, &"stagger", [Vector3(way.x, 0.0, way.z).normalized() * TUNING.bonk_push * clampf(blow / TUNING.hit_floors, 0.3, 1.0)])
		return 0.0
	var time := seconds(blow)
	var push := way * remap(clampf(blow, TUNING.hit_floors, TUNING.hit_most), TUNING.hit_floors, TUNING.hit_most, TUNING.flies_least, TUNING.flies_most)
	push.y = maxf(push.y, 1.2 + push.length() * 0.2)
	if hands != null:
		hands.let_go_of_everything(push)
		Net.tell_all(hands, &"bonk", [blow])
		hands.floored.emit(time, by)
	player.knock_down(time, push)
	return time
