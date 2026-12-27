class_name RunTiger
## The tiger, how hungry it is, and its cage. Read it freely; only Run changes it.
## Out of the cage it is taken to be on the truck: where exactly is the business of whoever moves it.

enum Mood { CALM, RESTLESS, ANGRY, OUT }     ## RESTLESS: it growls. ANGRY: it shakes the cage. OUT: it rampages
enum Cage { ABOARD, OFF, GONE }              ## OFF: it slid off and lies at cage_at. GONE: into the ravine

var hunger: float            ## share
var in_cage := true
var stays_until := 0.0       ## in the run's time: when it walks out, if the door is open then
var door_open := false
var latched := true          ## a door that is only shut opens as soon as it is angry
var straps: int              ## still holding
var shaken := 0.0            ## seconds it has shaken at the strap that goes next
var spared_until := 0.0      ## in the run's time: no blow tears a strap before
var damage := 0.0            ## the cage's, a share
var cage := Cage.ABOARD
var cage_at := 0.0           ## along the route, while it is OFF

var _tuning: RunTuning


func _init(tuning: RunTuning) -> void:
	_tuning = tuning
	hunger = tuning.hunger_at_start
	straps = tuning.straps


func mood() -> Mood:
	if not in_cage:
		return Mood.OUT
	if hunger >= _tuning.angry_at:
		return Mood.ANGRY
	return Mood.RESTLESS if hunger >= _tuning.restless_at else Mood.CALM


## The hunger at which it breaks a latched door: less for a battered cage.
func breaks_at() -> float:
	return 1.0 - damage * _tuning.damage_weakens


# --- Called by Run ---

func step(now: float, delta: float) -> void:
	hunger = minf(hunger + _tuning.hunger_per_second * delta, 1.0)
	if not in_cage:
		return
	if mood() == Mood.ANGRY and straps > 0:
		shaken += delta
		if shaken >= _tuning.strap_seconds:
			undo_strap()
	if door_open:
		in_cage = now < stays_until
	elif hunger >= breaks_at():
		damage = minf(damage + _tuning.break_damage, 1.0)
		_burst_out()
	elif not latched and mood() == Mood.ANGRY:
		_burst_out()


## Meat thrown into the cage. If it is out, that brings it back in, through an open door; shut it before it has eaten.
func feed(now: float) -> bool:
	if cage == Cage.GONE or (not in_cage and (not door_open or cage != Cage.ABOARD)):
		return false
	in_cage = true
	hunger = maxf(hunger - _tuning.meat_feeds, 0.0)
	stays_until = now + _tuning.stays_seconds
	return true


## Inside, it stays a moment if the door is open.
func put(into_cage: bool, now: float) -> bool:
	if cage == Cage.GONE or in_cage == into_cage:
		return false
	in_cage = into_cage
	stays_until = now + _tuning.notices_seconds
	return true


func set_latch(on: bool) -> bool:
	if cage == Cage.GONE or door_open or latched == on:
		return false
	latched = on
	return true


func open_door(now: float) -> bool:
	if cage == Cage.GONE or door_open or latched:
		return false
	door_open = true
	stays_until = maxf(stays_until, now + _tuning.notices_seconds)
	return true


func shut_door() -> bool:
	if cage == Cage.GONE or not door_open:
		return false
	door_open = false
	return true


func undo_strap() -> bool:
	if straps == 0:
		return false
	straps -= 1
	shaken = 0.0
	return true


func fasten_strap() -> bool:
	if cage != Cage.ABOARD or straps >= _tuning.straps:
		return false
	straps += 1
	return true


## Something ran into it, or threw it about: that hurts the cage, and tears a strap.
func hit_cage(speed: float, now: float) -> bool:
	if cage == Cage.GONE:
		return false
	var torn := speed >= _tuning.strap_batter and _tear_strap(now)
	if speed <= _tuning.cage_hit_free:
		return torn
	damage = minf(damage + (speed - _tuning.cage_hit_free) * _tuning.cage_hit_damage, 1.0)
	return true


## What it stands on ran into something.
func crash(speed: float, now: float) -> bool:
	return speed >= _tuning.strap_crash and _tear_strap(now)


## One at a time: a crash is often several blows.
func _tear_strap(now: float) -> bool:
	if now < spared_until or not undo_strap():
		return false
	spared_until = now + _tuning.strap_spared
	_anger()
	return true


## No blow makes a calm tiger break out at once: it only shakes the cage sooner.
func _anger() -> void:
	hunger = maxf(hunger, minf(hunger + _tuning.blow_angers, _tuning.angry_at))


## Off the deck, or moved while it lies on the road.
func drop_cage(at: float) -> bool:
	if cage == Cage.GONE or (cage == Cage.OFF and cage_at == at):
		return false
	if cage == Cage.ABOARD:
		_anger()
	cage = Cage.OFF
	cage_at = at
	straps = 0
	shaken = 0.0
	return true


## Back on the deck, not strapped down yet.
func load_cage() -> bool:
	if cage != Cage.OFF:
		return false
	cage = Cage.ABOARD
	cage_at = 0.0
	return true


func lose_cage() -> bool:
	if cage == Cage.GONE:
		return false
	cage = Cage.GONE
	straps = 0
	return true


func _burst_out() -> void:
	door_open = true
	latched = false
	in_cage = false


func to_data() -> Dictionary:
	return {
		"hunger": hunger, "in_cage": in_cage, "stays_until": stays_until, "door_open": door_open, "latched": latched,
		"straps": straps, "shaken": shaken, "spared_until": spared_until, "damage": damage, "cage": cage, "cage_at": cage_at,
	}


## null if the data is no good.
static func from_data(data: Variant, tuning: RunTuning) -> RunTiger:
	var reader := PlainReader.new(data)
	var tiger := RunTiger.new(tuning)
	tiger.hunger = reader.number("hunger", 0.0, 1.0)
	tiger.in_cage = reader.flag("in_cage")
	tiger.stays_until = reader.number("stays_until")
	tiger.door_open = reader.flag("door_open")
	tiger.latched = reader.flag("latched")
	tiger.straps = reader.whole("straps", 0, tuning.straps)
	tiger.shaken = reader.number("shaken")
	tiger.spared_until = reader.number("spared_until")
	tiger.damage = reader.number("damage", 0.0, 1.0)
	tiger.cage = reader.whole("cage", 0, Cage.size() - 1) as Cage
	tiger.cage_at = reader.number("cage_at")
	return tiger if reader.ok else null
