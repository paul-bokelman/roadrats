class_name HandsWork
extends RefCounted
## Drinking, eating, swallowing, pouring: his own machine says that he does it (Hands.working), the host what comes of it.

const TIPS := 0.35                  ## seconds until a can is tipped far enough

var _hands: Hands
var _for := 0.0                     ## seconds he has been at it


func _init(hands: Hands) -> void:
	_hands = hands


## He has something else in his hands.
func begin() -> void:
	_for = 0.0


static func seconds_of(does: ThingDef.Work) -> float:
	match does:
		ThingDef.Work.DRINK: return Hands.TUNING.drink_seconds
		ThingDef.Work.SWALLOW: return Hands.TUNING.gulp
	return Hands.TUNING.bites


func step(delta: float) -> void:
	var main := _hands.main()
	var thing := main.thing if main != null else null
	var does := thing.work() if thing != null else ThingDef.Work.NOTHING
	var on := _hands.working and does not in [ThingDef.Work.NOTHING, ThingDef.Work.SWING, ThingDef.Work.TAKE]
	_for = _for + delta if on else 0.0
	for hold: HandsHold in _hands.holds:
		hold.use(does if on and hold.thing == thing else ThingDef.Work.NOTHING, delta)
	if thing == null:
		return
	if on and does == ThingDef.Work.DRINK:
		thing.parts.uncover()
	if thing.contents != null:
		thing.contents.show_running(on and does == ThingDef.Work.POUR and _for > TIPS)
	if not on or not Net.is_host():
		return
	if does == ThingDef.Work.POUR:
		if _for > TIPS:
			_pour(thing, delta)
	elif _for >= seconds_of(does):
		_for = 0.0
		Things.here(_hands).used_up.emit(thing, _hands.player)
		if does == ThingDef.Work.DRINK:
			thing.contents.left = 0.0       # (the bottle stays in his hand)
		else:
			Things.here(_hands).take_away(thing)


func _pour(thing: Thing, delta: float) -> void:
	var player := _hands.player
	var out := thing.contents.take(thing.def.pours * delta)
	var socket := Socket.before(player.eyes(), player.facing(), thing)
	if socket != null and out > 0.0:
		socket.poured.emit(out, player)
