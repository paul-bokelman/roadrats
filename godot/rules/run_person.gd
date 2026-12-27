class_name RunPerson
## One player's place in a run, and what he has drunk and swallowed. Only Run changes it.

enum State { UP, DOWN, DEAD }

## What players read when a pill starts to work.
const PILL_WORDS: Dictionary[StringName, String] = {
	&"huge_head": "Your head feels enormous",
	&"tiny_voice": "Your voice has shrunk",
	&"deep_voice": "Your voice has sunk",
	&"upside_down": "The sky is down there now",
	&"moon_jumps": "You weigh nothing",
	&"cactus_friends": "Your friends are cacti",
}

var who: String             ## the player's id, the same whenever he comes back
var here := true            ## false while he is disconnected: his record waits for him
var state := State.UP       ## DEAD: a ghost until the next stop
var down_until := 0.0       ## in the run's time (Run.now), like every time here
var is_left := false        ## left behind: too far from the truck, on foot
var turned_up := 0          ## how often the rules have put him beside the truck; each time his body must be moved there
var beers := 0              ## how many he feels now
var beer_until := 0.0       ## when he feels one less
var pill := &""             ## what the last pill does to him, or nothing
var pill_until := 0.0

var _tuning: RunTuning


func _init(whose: String, tuning: RunTuning) -> void:
	who = whose
	_tuning = tuning


func is_alive() -> bool:
	return state != State.DEAD


## On his feet and able to do things.
func can_act() -> bool:
	return here and state == State.UP


## Times the blow it takes to floor him.
func toughness() -> float:
	return 1.0 + beers * _tuning.beer_tough


## How much he drifts and sways, from 0 to 1.
func drunk() -> float:
	return float(beers) / _tuning.beers_most


# --- Called by Run ---

func step(now: float) -> void:
	if state == State.DOWN and now >= down_until:
		state = State.UP
	while beers > 0 and now >= beer_until:
		beers -= 1
		beer_until += _tuning.beer_seconds
	if pill != &"" and now >= pill_until:
		pill = &""


## A second blow only counts if it keeps him down longer.
func knock_down(now: float, seconds: float) -> bool:
	var until := now + seconds / toughness()
	if state == State.DEAD or seconds <= 0.0 or (state == State.DOWN and until <= down_until):
		return false
	state = State.DOWN
	down_until = until
	return true


## A ghost has slept it off.
func die() -> bool:
	if state == State.DEAD:
		return false
	state = State.DEAD
	is_left = false
	sober_up()
	return true


## Beside the truck, on his feet.
func turn_up() -> void:
	state = State.UP
	is_left = false
	turned_up += 1


## They stack, and the last one drunk decides when they start to wear off.
func drink(now: float) -> void:
	beer_until = now + _tuning.beer_seconds
	beers = mini(beers + 1, _tuning.beers_most)


## chance: any whole number; it picks what happens, never the same as what he has already.
func swallow(now: float, chance: int) -> void:
	var others := _tuning.pills.filter(func(each: StringName) -> bool: return each != pill)
	pill = others[posmod(chance, others.size())]
	pill_until = now + _tuning.pill_seconds


func sober_up() -> void:
	beers = 0
	pill = &""


func to_data() -> Dictionary:
	return {
		"who": who, "here": here, "state": state, "down_until": down_until, "is_left": is_left, "turned_up": turned_up,
		"beers": beers, "beer_until": beer_until, "pill": String(pill), "pill_until": pill_until,
	}


## null if the data is no good.
static func from_data(data: Variant, tuning: RunTuning) -> RunPerson:
	var reader := PlainReader.new(data)
	var person := RunPerson.new(reader.text("who"), tuning)
	person.here = reader.flag("here")
	person.state = reader.whole("state", 0, State.size() - 1) as State
	person.down_until = reader.number("down_until")
	person.is_left = reader.flag("is_left")
	person.turned_up = reader.amount("turned_up")
	person.beers = reader.whole("beers", 0, tuning.beers_most)
	person.beer_until = reader.number("beer_until")
	person.pill = StringName(reader.text("pill"))
	person.pill_until = reader.number("pill_until")
	return person if reader.ok else null
