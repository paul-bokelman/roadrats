class_name HandSounds
extends SoundPart
## What the crew does with its hands, for as long as it does it: opening and eating, pouring, and the groan of whoever lifts,
## drags or pushes something heavy, a hand closing on a rail and fingers that slip off it. (One grab, one throw, one blow:
## Hands says those itself.)

const PUSHES_WITHIN := 14.0                ## metres from the truck's middle: the trailer's end

var _worked: Dictionary[int, ThingDef.Work] = {}   ## authority -> what he was doing when last looked at
var _bite_in: Dictionary[int, float] = {}
var _strains: Dictionary[int, float] = {}          ## who heaves -> seconds until he groans again
var _pours: Dictionary[Thing, SoundLoop] = {}
var _truck: Truck
var _groan_in := 0.0
var _holds: Dictionary[int, bool] = {}             ## who has hold of a rail


func setup(truck: Truck) -> void:
	_truck = truck


func look(delta: float) -> void:
	_push_the_rig(delta)
	for player: Player in Player.everyone:
		var hands := Hands.of(player)
		if hands == null:
			continue
		var main := hands.main()
		var thing := main.thing if main != null else null
		_works(player, thing, thing.work() if thing != null and hands.working else ThingDef.Work.NOTHING, delta)
		_heaves(player, hands, delta)
		_grips(player, hands)
	_mind_pouring()


func _works(player: Player, thing: Thing, does: ThingDef.Work, delta: float) -> void:
	var was: ThingDef.Work = _worked.get(player.authority, ThingDef.Work.NOTHING)
	_worked[player.authority] = does
	if does == ThingDef.Work.DRINK and was != does:
		Audio.play(&"bottle_open", thing.global_position)
	if does != ThingDef.Work.EAT:
		_bite_in[player.authority] = 0.0
		return
	_bite_in[player.authority] -= delta
	if _bite_in[player.authority] < 0.0:
		_bite_in[player.authority] = any(T.bites_every)
		Audio.play(&"bite", player.eyes())


## He groans a moment after he has taken the weight (a nudge is none), then whenever he has breath for it.
func _heaves(player: Player, hands: Hands, delta: float) -> void:
	var friend := hands.haul.friend
	var drags := is_instance_valid(friend) and friend.down
	if not drags and hands.heavy.thing == null and not player.pushing:
		_strains.erase(player.authority)
		return
	if not _strains.has(player.authority):
		_strains[player.authority] = T.strains_after
		if drags:
			Audio.play(&"drag_out", friend.global_position)
			_strains[player.authority] = any(T.strains_every)
	_strains[player.authority] -= delta
	if _strains[player.authority] < 0.0 and not player.down:
		_strains[player.authority] = any(T.strains_every)
		Audio.play(&"grunt_effort", player.eyes(), T.own_strain if player.is_mine else 1.0)


## A hand closes on what he rides (planks) or on a rail of iron; it opens without his wanting to when he is spent.
func _grips(player: Player, hands: Hands) -> void:
	var holds := hands.rail != null
	if holds == _holds.get(player.authority, false):
		return
	_holds[player.authority] = holds
	var at := player.eyes() + Vector3.DOWN * 0.4
	if holds:
		Audio.play(&"grip_wood" if hands.rail is Ride else &"grip_iron", at, T.own_strain if player.is_mine else 1.0)
	elif player.get(&"spent") == true:
		Audio.play(&"grip_slip", at)


## Who pushes is only known to the host, but not that somebody does: it is whoever walks there.
func _push_the_rig(delta: float) -> void:
	if _truck == null or _truck.push.strength == 0:
		_groan_in = T.strains_after
		return
	_groan_in -= delta
	if _groan_in > 0.0:
		return
	_groan_in = any(T.strains_every)
	var pushers := Player.everyone.filter(func(who: Player) -> bool:
		return who.seat == null and who.ride == null and not who.down and who.global_position.distance_to(_truck.global_position) < PUSHES_WITHIN)
	if not pushers.is_empty():
		var who := pushers.pick_random() as Player
		Audio.play(&"grunt_effort", who.eyes(), T.own_strain if who.is_mine else 1.0)


## Whatever runs out of something, in a hand or lying on its side.
func _mind_pouring() -> void:
	for thing: Thing in _pours.keys():
		if not is_instance_valid(thing) or thing.contents == null or not thing.contents.running:
			_pours[thing].end(0.2)
			_pours.erase(thing)
	for thing: Thing in Thing.all:
		if thing.contents != null and thing.contents.running and not _pours.has(thing):
			_pours[thing] = Audio.loop(&"water_pour", thing)
			_pours[thing].to(1.0, 0.15)
