class_name ThingUse
extends Interactable
## What the use button does to a thing that lies there: opens it, takes one of what is in it (whoever has a hand free), shuts it.
## A thing without this he just picks up; one with it he picks up with the reach button.

enum Does { NOTHING, OPEN, TAKE, SHUT }

const PROMPTS: Dictionary[Does, String] = {Does.NOTHING: "", Does.OPEN: "Open", Does.TAKE: "Take one", Does.SHUT: "Shut"}

var _thing: Thing


func setup(thing: Thing) -> void:
	_thing = thing
	seen_at = thing                 # (riding, its shapes are on the still copy of the truck)


func does_for(player: Player) -> Does:
	if not enabled or player == null or not _thing.is_free():
		return Does.NOTHING
	var lid := _thing.lid
	if lid != null and not lid.is_open:
		return Does.OPEN
	if _thing.contents != null and _thing.contents.left >= 1.0 and Hands.of(player) != null and Hands.of(player).hand_for_one(_thing) >= 0:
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
		Does.TAKE: Hands.of(by as Player).take_one(_thing)
		_: return
	used.emit(by)
