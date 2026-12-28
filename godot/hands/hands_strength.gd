class_name HandsStrength
extends RefCounted
## What his strength means for his hands, on the host: spent, they open and drop everything; and what he eats or drinks
## up gives him some of it back at once, as its def says (ThingDef.food).

var _hands: Hands


func _init(hands: Hands) -> void:
	_hands = hands
	hands.player.spent_changed.connect(_spent)


## From the first thing he takes: before that there may be no Things here.
func listen_for_food() -> void:
	var things := Things.here(_hands) if Net.is_host() else null
	if things != null and not things.used_up.is_connected(_fed):
		things.used_up.connect(_fed)


func _spent(on: bool) -> void:
	if on and Net.is_host():
		_hands.let_go_of_everything()


func _fed(thing: Thing, by: Player) -> void:
	if by == _hands.player and thing != null and thing.def.food > 0.0:
		_hands.player.refresh(thing.def.food)
