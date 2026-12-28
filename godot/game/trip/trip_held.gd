class_name TripHeld
## What the buttons do with what this machine's player has in his hands, or at his seat, in words: for the corner of the HUD. It
## shows for a moment after something changed, for whoever is new to it. What a ghost waits for stays there.

const SHOWS := 7.0                   ## seconds
const SEAT_SHOWS := 8.0              ## seconds the seat's buttons are named
const SEAT_TIMES := 2                ## the first times he sits down only: after that he knows

const WORKS: Dictionary[ThingDef.Work, String] = {
	ThingDef.Work.NOTHING: "Throw", ThingDef.Work.SWING: "Swing", ThingDef.Work.DRINK: "Drink", ThingDef.Work.EAT: "Eat",
	ThingDef.Work.SWALLOW: "Swallow", ThingDef.Work.POUR: "Pour", ThingDef.Work.TAKE: "Take one"}
const TAPPED: Array[ThingDef.Work] = [ThingDef.Work.TAKE]


## since: seconds since he sat down, or since that came into his hands. sat: how many times he has sat down in this run.
static func lines(place: TripPlace, me: Player, since: float, sat := 1) -> Array[UiKeyLine]:
	var person := place.person(me)
	if person == null or place.run.is_over():
		return []
	if not person.is_alive():
		return [UiKeyLine.make("Dead until the next stop" if somebody_lives(place.run) else "Back in a moment")]
	if person.is_left:
		return [UiKeyLine.make("Left behind until the next stop")]
	if me.seat != null:
		return _seated(me) if since < SEAT_SHOWS and sat <= SEAT_TIMES else ([] as Array[UiKeyLine])
	return _held(Hands.of(me)) if since < SHOWS else ([] as Array[UiKeyLine])


static func somebody_lives(run: Run) -> bool:
	return run.crew.any(func(each: RunPerson) -> bool: return each.here and each.is_alive())


static func _seated(me: Player) -> Array[UiKeyLine]:
	var out: Array[UiKeyLine] = []
	if me.seat.drives:
		out = [UiKeyLine.make("Drive", &"move_forward"), UiKeyLine.make("Brake", &"move_back")]
	else:
		out = [UiKeyLine.make("Grab the wheel", &"reach", true)]
	out.append(UiKeyLine.make("Handbrake", &"jump"))
	if me.local.at_hand == null:                        # (use does that then: the prompt says so)
		out.append(UiKeyLine.make("Get out", &"use"))
	return out


static func _held(hands: Hands) -> Array[UiKeyLine]:
	if hands.heavy.thing != null or hands.haul.friend != null:
		return [UiKeyLine.make("Throw", &"punch", true)]
	var main := hands.main()
	if main == null:
		return []
	var work := main.thing.work()
	return [UiKeyLine.make(WORKS[work], &"punch", work not in TAPPED), UiKeyLine.make("Put down", &"throw")]
