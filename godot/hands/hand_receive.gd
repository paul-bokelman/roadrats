class_name HandReceive
extends Interactable
## Every player's Hands have one. Somebody in a seat of the cab, where the use button would get him out, gives with it what he holds:
## to whoever sits beside him, or stands behind the cab at its window. On his feet he gives without it (HandsActs).

var _hands: Hands


func setup(hands: Hands) -> void:
	_hands = hands
	name = "Receive"
	prompt = "Give"
	seen_at = hands.player
	reach = 3.0                     # (from his eyes to the other's feet; Hands.perform measures better)


func can_use(by: Node) -> bool:
	var giver := by as Player
	if giver == null or giver == _hands.player or giver.seat == null or not _hands.player.can_act():
		return false
	var main := Hands.of(giver).main() if Hands.of(giver) != null else null
	return main != null and _hands.hand_for(main.thing) >= 0


func use(by: Node) -> void:
	if can_use(by):
		Hands.of(by as Player).perform(&"give", _hands.player)
		used.emit(by)
