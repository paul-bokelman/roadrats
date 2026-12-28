class_name Hands
extends Node
## A player's two hands, on every machine: Hands.give(player), and Hands.of(player) finds them. What they do is in the parts:
##   HandsHold   one hand's (or both hands') own thing, fixed to his view    HandsHeavy  something heavy, by physics
##   HandsHaul   a friend he has hold of                                      HandsMotion where his arms are, every picture
##   HandsWork   drinking, eating, pouring
##   HandsActs   only his own machine: buttons -> what he asks for (HandsAim: what he looks at)
## He asks (ask()), the host does it if it is allowed (perform()) and tells everybody who holds what.

signal floored(seconds: float, by: Player)     ## host: a blow knocked him out

enum Flag { REACHING = 1, WORKING = 2, CLIMBS = 4 }

const LEFT := 0
const RIGHT := 1
const TUNING: HandsTuning = preload("res://hands/hands_tuning.tres")
const PRIORITY := 5                       ## after everybody has moved
const FORWARD := 0.30                     ## metres: his own camera is that far in front of his middle

static var _of: Dictionary[Player, Hands] = {}

var player: Player
var holds: Array[HandsHold] = []          ## left, right. What takes both hands is in the right one's
var heavy := HandsHeavy.new(self)
var haul := HandsHaul.new(self)
var receive := HandReceive.new()
var motion := HandsMotion.new(self)
var work := HandsWork.new(self)
var acts: HandsActs = null                ## his own machine's only

# What his own machine says and the others hear (net_state):
var wind := 0.0                           ## how far he has wound up, 0 to 1
var reaching := false                     ## a hand held out
var working := false                      ## he does with it what it is for: drinks, pours
var rail: Node3D = null                   ## he holds on to this: what he rides on, or a HandRail
var rail_at := Vector3.ZERO               ## there, seen from it
var ledge := Vector3.INF                  ## the edge he pulls himself up on, seen from what he is on; INF: none

var _swing_left := 0.0                    ## host: his fists aren't back yet


# --- Making them -----------------------------------------------------------------------------------------------------------

static func give(to: Player) -> Hands:
	if _of.has(to):
		return _of[to]
	var made := Hands.new()
	made.name = "Hands"
	made.player = to
	to.add_child(made)
	return made


## Everybody under it, and whoever comes later.
static func give_all(players: Players) -> void:
	for child: Node in players.get_children():
		if child is Player:
			give(child as Player)
	players.child_entered_tree.connect(func(child: Node) -> void:
		if child is Player and not child.is_node_ready():
			child.ready.connect(func() -> void: give(child as Player), CONNECT_ONE_SHOT))


static func of(whose: Player) -> Hands:
	return _of.get(whose)


func _enter_tree() -> void:
	_of[player] = self


func _exit_tree() -> void:
	let_go_here()
	_of.erase(player)


func _ready() -> void:
	process_physics_priority = PRIORITY
	process_priority = -2                 # (before he is drawn, after his view)
	holds = [HandsHold.new(self, -1.0), HandsHold.new(self, 1.0)]
	add_child(Synced.make(player.authority))
	receive.setup(self)
	add_child(receive)
	player.spent_changed.connect(_spent)
	if player.local != null:
		acts = HandsActs.new(self)
		player.local.process_priority = -4
		player.local.view.process_priority = -3
	for thing: Thing in Thing.all:
		if thing.def != null and thing.def.is_small():
			thing.let_through(player)
	Net.player_ready.connect(_tell_newcomer)


# --- What anybody may ask ---------------------------------------------------------------------------------------------------

## What the buttons work on: the right hand's, or else the left one's; with a jar in the right one, the pill he took out of
## it. Null: he has nothing of his own in them.
func main() -> HandsHold:
	if holds[RIGHT].thing != null:
		if holds[LEFT].thing != null and holds[LEFT].thing.kind == holds[RIGHT].thing.def.gives:
			return holds[LEFT]
		return holds[RIGHT]
	return holds[LEFT] if holds[LEFT].thing != null else null


func has_both_full() -> bool:
	return holds[RIGHT].thing != null and (holds[LEFT].thing != null or not holds[RIGHT].grip.one)


func is_empty() -> bool:
	return main() == null and heavy.thing == null and haul.friend == null


func find(thing: Thing) -> HandsHold:
	for hold: HandsHold in holds:
		if hold.thing == thing:
			return hold
	return null


## The hand that would take this, or -1.
func hand_for(thing: Thing) -> int:
	return _hand_for(thing.def)


## And for one of what is in this.
func hand_for_one(box: Thing) -> int:
	return _hand_for(Content.find(&"thing", box.def.gives) as ThingDef) if box.def.gives != &"" else -1


## Shrunk, he can't get his arms round what takes two, nor hold what is heavier than he is.
func is_too_small() -> bool:
	return player.size < TUNING.too_small


func _hand_for(def: ThingDef) -> int:
	if heavy.thing != null or haul.friend != null or player.down:
		return -1
	if player.spent and not def.is_small():      # (what fits in one hand he still takes: a bottle of water)
		return -1
	if not def.is_small():
		return RIGHT if main() == null and not is_too_small() else -1
	if player.seat != null and not player.seat.drives and holds[LEFT].thing == null:
		return LEFT                    # (what there is to take in the cab is on that side of him)
	if holds[RIGHT].thing == null:
		return RIGHT
	return LEFT if holds[LEFT].thing == null and holds[RIGHT].grip.one else -1


## What is left of his walking speed (PlayerMovement asks).
func pace() -> float:
	var out := 1.0
	for hold: HandsHold in holds:
		if hold.thing != null:
			out -= hold.thing.def.mass * TUNING.slow_per_kilo
	return maxf(out, TUNING.slowest) * heavy.pace() * haul.pace()


## His eyes, seen from what he stands on, as every machine reckons it: throws start here.
func view() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)), player.in_frame().origin + Vector3.UP * player.eye_height())


## And as it is drawn: his own camera, or before a friend's chest.
func view_shown() -> Transform3D:
	if player.local != null and not motion.from_outside:
		return player.local.view.global_transform.orthonormalized()
	var at := player.shown_transform()
	var figure := motion.figure()
	var tall := player.eye_height() * (Figure.TUNING.eye_height / player.tuning.eye_height if figure != null else 1.0)
	var way := Basis(Vector3.UP, player.yaw)
	var frame := player.ride.shown_transform().basis if player.ride != null else Basis.IDENTITY
	return Transform3D(frame * way * Basis(Vector3.RIGHT, clampf(player.pitch, -0.7, 0.9)), at.origin + frame * (Vector3.UP * tall + way * Vector3.FORWARD * FORWARD * player.size))


# --- Asking ----------------------------------------------------------------------------------------------------------------------

func ask(what: StringName, target: Node = null, way := Vector3.ZERO) -> void:
	Net.ask_host(self, &"ask_do", [what, target, way])


func ask_do(what: StringName, target: Node, way: Vector3) -> void:
	if Net.asking == player.authority and way.is_finite():
		perform(what, target, way)


## Host: does what he asked for, if he may and can reach it. way: seen from what he stands on.
func perform(what: StringName, target: Node, way := Vector3.ZERO) -> void:
	if not player.can_act():
		return
	var thing := target as Thing
	var friend := target as Player
	match what:
		&"pick_up":
			if thing != null and thing.is_free() and not thing.def.is_heavy() and hand_for(thing) >= 0 and _reaches(thing):
				Net.tell_all(self, &"took", [thing, hand_for(thing)])
		&"put_down":
			if find(thing) != null:
				_release(thing, player.velocity * 0.6 + _ahead() * TUNING.put_down, Vector3.ZERO, false)
		&"throw":
			if find(thing) != null:
				var spin := view().basis * Vector3(randf_range(-6.0, -2.0), randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)) / sqrt(maxf(1.0, thing.def.mass * 0.3))
				_release(thing, way.limit_length(TUNING.throw_most), spin, true)
		&"give":
			var other := Hands.of(friend) if friend != null else null
			if main() != null and other != null and _near(friend) and friend.can_act() and other.hand_for(main().thing) >= 0:
				var given := main().thing
				Net.tell_all(self, &"lost", [given, false])
				Net.tell_all(other, &"took", [given, other.hand_for(given)])
		&"take_one":
			if find(thing) != null:
				take_one(thing)
		&"put_in":
			var socket := target as Socket
			if main() != null and socket != null and socket.fits(main().thing) and player.eyes().distance_to(socket.global_position) < socket.reach + TUNING.slack:
				socket.fill(main().thing, player)
		&"grab":
			if thing != null and thing.def.is_heavy() and is_empty() and not is_too_small() and not player.spent and thing.held_by == null and thing.holders.size() < 2 and _reaches(thing):
				Net.tell_all(self, &"has_heavy", [thing])
		&"haul":
			if friend != null and friend != player and is_empty() and not is_too_small() and not player.spent and friend.seat == null and _near(friend):
				Net.tell_all(self, &"has_friend", [friend])
		&"let_go":
			_let_go_big()
		&"heave":
			heavy.heave(way.limit_length(TUNING.throw_most))
		&"fling":
			if haul.friend != null:
				var flung := haul.friend
				_let_go_big()
				Net.tell(flung.authority, Hands.of(flung), &"be_thrown", [player.frame().basis * way.limit_length(TUNING.fling_hard * 1.3)])
				Net.tell_all(self, &"swung", [HandsMotion.Move.FLING, HandsMotion.BOTH, RIGHT])
		&"hit":
			_hit(target, way)


## Host: one of what is in it (a jar, an open cooler; it may be in his other hand) comes into his hand.
func take_one(box: Thing) -> void:
	var side := hand_for_one(box)
	if side < 0 or not player.can_act():
		return
	var one := Things.here(self).take_out(box)
	if one != null:
		Net.tell_all(self, &"took", [one, side])


## Host: a shove (way is 1 long), or a fist or whatever he swings (up to 2: all he has).
func _hit(target: Node, way: Vector3) -> void:
	if _swing_left > 0.0 or way.is_zero_approx():
		return
	var power := clampf(way.length() - 1.0, 0.0, 1.0)
	var swings := main().thing.def.swings if main() != null and main().thing.work() == ThingDef.Work.SWING else 0.0
	_swing_left = (TUNING.swing_every if swings > 0.0 else TUNING.punch_every) * 0.6
	var kind := HandsMotion.Move.SWING if swings > 0.0 else (HandsMotion.Move.PUNCH if power > 0.0 else HandsMotion.Move.SHOVE)
	Net.tell_all(self, &"swung", [kind, power, RIGHT])
	if not is_instance_valid(target) or target == player:
		return
	var out := player.frame().basis * way.normalized()
	var friend := target as Player
	var thing := target as Thing
	if friend != null and not _near(friend) or thing != null and not (_reaches(thing) and thing.is_free()):
		return
	if friend == null and thing == null:
		var block := Component.of(target, Punchable)
		if block == null or Component.distance(player.eyes(), block) > TUNING.punch_reach + TUNING.slack:
			return
	var blow := lerpf(0.35, 1.0, power) * swings if swings > 0.0 else power * TUNING.punch_blow
	if friend != null and swings == 0.0 and power <= 0.0:
		Net.tell_all(Hands.of(friend), &"stagger", [out * TUNING.shove + Vector3.UP * 0.6])
	else:
		Hits.strike(target, (out + Vector3.UP * 0.12) * maxf(blow, TUNING.shove_thing if friend == null else 0.0), player)


func _reaches(thing: Thing) -> bool:
	return thing.distance_to(player.eyes()) <= TUNING.takes_from + TUNING.slack


func _near(other: Player) -> bool:
	var up := other.frame().basis * Vector3.UP * other.body_height()
	var feet := other.place().origin
	return player.eyes().distance_to(Geometry3D.get_closest_point_to_segment(player.eyes(), feet, feet + up)) <= TUNING.takes_from + TUNING.slack


func _ahead() -> Vector3:
	return Basis(Vector3.UP, player.yaw) * Vector3.FORWARD


# --- The host lets go -----------------------------------------------------------------------------------------------------------------

## velocity: seen from what he stands on.
func _release(thing: Thing, velocity: Vector3, spin: Vector3, thrown: bool) -> void:
	var hold := find(thing)
	var at := hold.clear_place()
	var seen := thing.look.global_transform
	Net.tell_all(self, &"lost", [thing, thrown])
	thing.in_hand_at(player.ride, at)
	thing.fly(velocity, spin, player if thrown else null)
	thing.seen_at(seen)


func _let_go_big() -> void:
	if heavy.thing != null:
		Net.tell_all(self, &"has_heavy", [null])
	if haul.friend != null:
		Net.tell_all(self, &"has_friend", [null])


## Host. push: as he is thrown.
func let_go_of_everything(push := Vector3.ZERO) -> void:
	_let_go_big()
	for hold: HandsHold in holds:
		if hold.thing != null:
			_release(hold.thing, player.velocity + player.frame().basis.inverse() * push * randf_range(0.4, 0.8), Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4)), false)


## His strength is gone: his hands open.
func _spent(on: bool) -> void:
	if on and Net.is_host():
		let_go_of_everything()


## Host: what he eats and drinks gives him strength back at once, as its def says. (From the first thing he takes: before
## that there may be no Things here.)
func _listen_for_food() -> void:
	var things := Things.here(self) if Net.is_host() else null
	if things != null and not things.used_up.is_connected(_fed):
		things.used_up.connect(_fed)


func _fed(thing: Thing, by: Player) -> void:
	if by == player and thing != null and thing.def.food > 0.0:
		player.refresh(thing.def.food)


# --- Told to everybody -------------------------------------------------------------------------------------------------------------

func took(thing: Thing, side: int) -> void:
	if thing == null:
		return
	if thing.held_by != null:
		thing.held_by.forget(thing)
	holds[side].take(thing)
	_listen_for_food()
	work.begin()
	Audio.play(&"pill_rattle" if thing.def.work == ThingDef.Work.SWALLOW else &"grab", thing.global_position)
	if player.seat != null and player.look is PlayerFigure:
		(player.look as PlayerFigure).touch(thing.look, holds[side].grip.across())


func lost(thing: Thing, thrown: bool) -> void:
	var hold := find(thing)
	if hold == null:
		return
	var seen := thing.look.global_transform
	if thrown:
		Audio.play(&"throw", thing.global_position)
	if thrown and player.local == null:
		motion.start(HandsMotion.Move.FLING, 1.0, LEFT if hold.side < 0.0 else RIGHT)
	hold.clear()
	thing.leave_hand()
	HandsHold.slip_past(thing, player)
	thing.seen_at(seen)


## It is somebody else's now, or gone.
func forget(thing: Thing) -> void:
	var hold := find(thing)
	if hold != null:
		hold.clear()
		thing.held_by = null
	if heavy.thing == thing:
		heavy.take(null)


func has_heavy(thing: Thing) -> void:
	heavy.take(thing)


## On his own machine: a friend throws him. Right before the edge of a truck he is swung up over it, and lands there.
func be_thrown(push: Vector3) -> void:
	if player.seat == null and not player.ghost:
		push = player.local.movement.swing_over(push)
	player.fall(TUNING.fling_down, push)


func has_friend(friend: Player) -> void:
	haul.friend = friend
	if friend != null:
		Audio.play(&"grab", friend.global_position)


func swung(move: int, power: float, side: int) -> void:
	if player.local == null:              # (his own hands have moved already)
		motion.start(move as HandsMotion.Move, power, side)


## Something hit him, not hard enough to floor him, or somebody shoved him. push: metres a second, in the world.
func stagger(push: Vector3) -> void:
	Audio.play(&"shove", player.global_position)
	if player.local != null and not player.down:
		player.velocity += player.frame().basis.inverse() * push
		player.local.view.dip(push.length() * 1.5)


func bonk(blow: float) -> void:
	Audio.play(&"punch", player.global_position, clampf(blow / 100.0, 0.4, 1.0))


## Without a word to anybody: he is gone.
func let_go_here() -> void:
	for hold: HandsHold in holds:
		if hold.thing != null:
			var thing := hold.thing
			hold.clear()
			thing.leave_hand()
	heavy.take(null)
	haul.friend = null


func _tell_newcomer(id: int) -> void:
	if not Net.is_host():
		return
	for side in 2:
		if holds[side].thing != null:
			Net.tell(id, self, &"took", [holds[side].thing, side])
	if heavy.thing != null:
		Net.tell(id, self, &"has_heavy", [heavy.thing])
	if haul.friend != null:
		Net.tell(id, self, &"has_friend", [haul.friend])


# --- Every step, every picture ----------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_swing_left -= delta
	if Net.is_host() and not is_empty():
		if player.down:
			let_go_of_everything()
		elif player.seat != null and (heavy.thing != null or haul.friend != null or not main().grip.one):
			let_go_of_everything()
		elif is_too_small() and (heavy.thing != null or haul.friend != null or not main().grip.one):
			let_go_of_everything()
	if acts != null:
		acts.step(delta)
	for hold: HandsHold in holds:
		if hold.thing != null:
			hold.step(delta)
	work.step(delta)
	heavy.step(delta)
	haul.step(delta)


func _process(delta: float) -> void:
	motion.step(delta)


# --- The network ----------------------------------------------------------------------------------------------------------------------------

func net_state() -> Array:
	var flags := (Flag.REACHING if reaching else 0) | (Flag.WORKING if working else 0) | (Flag.CLIMBS if ledge.is_finite() else 0)
	var on := rail if is_instance_valid(rail) else null
	var ride := on as Ride
	return [wind, flags, ride.number if ride != null else 0, rail_at, "" if on == null or ride != null else String(on.get_path()), ledge if ledge.is_finite() else Vector3.ZERO]


func net_apply(state: Array) -> void:
	wind = state[0]
	reaching = (state[1] as int) & Flag.REACHING != 0
	working = (state[1] as int) & Flag.WORKING != 0
	rail = Ride.numbered(state[2] as int) if state[2] != 0 else (null if state[4] == "" else get_node_or_null(NodePath(state[4] as String)) as Node3D)
	rail_at = state[3]
	ledge = state[5] if state.size() > 5 and (state[1] as int) & Flag.CLIMBS != 0 else Vector3.INF
