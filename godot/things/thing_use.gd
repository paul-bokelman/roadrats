class_name ThingUse
extends Interactable
## What the use button does to a thing that lies there: opens it, takes one of what is in it (whoever has a hand free), shuts it.
## What has none of that he just picks up, by looking about there (HandsAim); only from a seat, where use gets out, this does it.

enum Does { NOTHING, OPEN, TAKE, SHUT, PICK_UP }

const PROMPTS: Dictionary[Does, String] = {Does.NOTHING: "", Does.OPEN: "Open", Does.TAKE: "Take one", Does.SHUT: "Shut", Does.PICK_UP: "Take"}

var _thing: Thing


func setup(thing: Thing) -> void:
	_thing = thing
	seen_at = thing                 # (riding, its shapes are on the still copy of the truck)


func does_for(player: Player) -> Does:
	if not enabled or player == null or not _thing.is_free():
		return Does.NOTHING
	var hands := Hands.of(player)
	if _thing.lid == null and _thing.def.gives == &"":
		return Does.PICK_UP if player.seat != null and hands != null and hands.hand_for(_thing) >= 0 else Does.NOTHING
	var lid := _thing.lid
	if lid != null and not lid.is_open:
		return Does.OPEN
	if _thing.contents != null and _thing.contents.left >= 1.0 and hands != null and hands.hand_for_one(_thing) >= 0:
		return Does.TAKE
	return Does.SHUT if lid != null else Does.NOTHING


## Whoever looks at it asks this first, so the prompt is about him.
func can_use(by: Node) -> bool:
	var does := does_for(by as Player)
	prompt = PROMPTS[does]
	return does != Does.NOTHING


func use(by: Node) -> void:
	match does_for(by as Player):
		Does.OPEN: _thing.lid.turn(true)
		Does.SHUT: _thing.lid.turn(false)
		Does.PICK_UP: Hands.of(by as Player).perform(&"pick_up", _thing)
		Does.TAKE: Hands.of(by as Player).take_one(_thing)
		_: return
	used.emit(by)
