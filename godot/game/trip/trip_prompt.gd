class_name TripPrompt
extends RefCounted
## What this machine's player looks at, and what his buttons would do to it, in words: for the HUD. Asked a few times a second.

var lines: Array[UiKeyLine] = []
var names: Node3D = null             ## goods get their name and price
var title := ""
var worth := 0

var _place: TripPlace


func _init(place: TripPlace) -> void:
	_place = place


func look(me: Player) -> void:
	lines = []
	names = null
	title = ""
	worth = 0
	var use := _place.uses.looked_at if _place.uses.looked_at != null else me.local.reach.usable()
	if me.seat != null:
		use = me.local.at_hand
	if use != null:
		_use(use, me.local.intent.reach_held)
	elif me.seat == null and me.can_act():
		_hands(me)


## The same as another one's, so nothing need be shown anew.
func says() -> String:
	return "%s%d%s" % [title if names != null else "", names.get_instance_id() if names != null else 0,
			lines.map(func(line: UiKeyLine) -> String: return line.words + line.action)]


func _use(use: Interactable, hand_out: bool) -> void:
	var goods := _place.shops.goods_of(use)
	if goods == null:
		if not use.prompt.is_empty():
			lines.append(UiKeyLine.make(use.prompt, &"use"))
		return
	names = goods
	title = String(goods.item).capitalize()
	worth = goods.price()
	if hand_out and goods.item not in Run.NOT_STOLEN:
		lines.append(UiKeyLine.make("Steal", &"use"))
	else:
		lines.append(UiKeyLine.make("Buy", &"use"))
		if goods.item not in Run.NOT_STOLEN:
			lines.append(UiKeyLine.make("Steal", &"reach", true))


func _hands(me: Player) -> void:
	var hands := Hands.of(me)
	var main := hands.main()
	if main != null:
		var socket := Socket.before(me.eyes(), me.facing(), main.thing)
		if socket != null and socket.fits(main.thing):
			lines.append(UiKeyLine.make(socket.prompt, &"use"))
			return
		if socket != null:
			lines.append(UiKeyLine.make("Pour", &"punch", true))
			return
	var aim := hands.acts.aim
	aim.look()
	if main != null and aim.friend != null and aim.friend.can_act():
		lines.append(UiKeyLine.make("Give", &"use"))
	elif aim.thing != null and aim.thing.def.is_heavy() and hands.is_empty():
		lines.append(UiKeyLine.make("Grab", &"reach", true))
	elif aim.thing != null and not aim.thing.def.is_heavy() and hands.hand_for(aim.thing) >= 0:
		lines.append(UiKeyLine.make("Take", &"use"))
	else:
		return
	if aim.thing != null and (main == null or aim.friend == null):
		names = aim.thing
		title = aim.thing.def.title
