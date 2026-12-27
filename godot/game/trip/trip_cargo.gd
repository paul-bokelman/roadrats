class_name TripCargo
extends Node
## The cage and the tiger in a run: Cargo joins them to the rules; here are the crew's side of it (whom it may hunt, knock over and
## kill) and meat: whoever holds some throws it with the use button, and picks it up again where it lies.
## (Meat in a hand is a name only, TripHands, so the tiger can't smell it there: with real hands, offer_meat(what he holds).)

var _place: TripPlace
var _cargo := Cargo.new()


func setup(place: TripPlace) -> void:
	_place = place
	process_physics_priority = Traveller.PRIORITY + 2      # (after TripUses has looked)
	_cargo.name = "Cargo"
	add_child(_cargo)
	_cargo.child_entered_tree.connect(_on_meat)
	_cargo.setup(place.run, RunTuning.standard(), place.cargo, place.tiger, place.way.metres)
	place.run.mood_changed.connect(_on_mood)
	place.tiger.hunts = _may_hunt
	place.tiger.knock = place.people.knock_down
	place.tiger.killed.connect(place.people.kill)


## Whether this machine's player would throw meat now.
func throws() -> bool:
	var me := _place.players.me()
	return me != null and me.seat == null and _place.uses.looked_at == null and me.local.reach.usable() == null \
			and _place.hands.item(me) == &"meat" and _place.uses.may(me)


func _physics_process(_delta: float) -> void:
	if _place == null or not throws():
		return
	var me := _place.players.me()
	if me.local.intent.use:
		Net.ask_host(self, &"ask_throw", [Vector3.FORWARD.rotated(Vector3.RIGHT, me.pitch).rotated(Vector3.UP, me.yaw)])


func _on_mood(mood: RunTiger.Mood) -> void:
	match mood:
		RunTiger.Mood.RESTLESS: _place.hud.say("It is getting hungry.")
		RunTiger.Mood.ANGRY: _place.hud.say("It shakes the cage!")
		RunTiger.Mood.OUT: _place.hud.say("It is out!")


func _on_meat(child: Node) -> void:
	if child is Meat:
		_place.uses.offer(child, child as Node3D, _pick_up.bind(child)).prompt = "Take the meat"


# --- The host -----------------------------------------------------------------------------------------------------------

func _may_hunt(who: Player) -> bool:
	var person := _place.person(who)
	return person != null and person.is_alive() and not _place.run.is_over()


## way: where he looks.
func ask_throw(way: Vector3) -> void:
	var by: Player = _place.players.of_id.get(Net.asking)
	if by == null or by.seat != null or not way.is_finite() or _place.hands.item(by) != &"meat" or not _place.uses.may(by):
		return
	var to := way.normalized()
	_place.hands.take(by)
	_cargo.throw_meat(Transform3D(Basis.IDENTITY, by.eyes() + to * _place.tuning.throws_from), by.true_velocity() + to * _place.tuning.throws_at)


func _pick_up(by: Player, _other: bool, meat: Meat) -> void:
	if _place.hands.item(by) == &"" and not meat.is_queued_for_deletion():
		Net.tell_all(_cargo, &"take_meat", [NodePath(meat.name)])
		_place.hands.give(by, &"meat")
