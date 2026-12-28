class_name TripLoot
extends Node
## What lies at the finds beside the road: the host lays it on a find's spots when somebody first comes near (the ground is
## solid only round the truck and the crew), by the run's seed, from the things' list (Things.LOOT). Found money goes to the wad.

const LOOKS_EVERY := 60              ## steps

var laid: Array[int] = []            ## host: the finds that have their loot

var _place: TripPlace
var _steps := 0
var _cash := 0


func setup(place: TripPlace) -> void:
	_place = place
	_cash = place.run.cash
	set_physics_process(Net.is_host())
	if Net.is_host():
		place.things.cash_found.connect(func(amount: int, _by: Player) -> void: place.run.found_cash(amount))
	place.run.cash_changed.connect(_on_cash)


func _physics_process(_delta: float) -> void:
	_steps += 1
	if _steps % LOOKS_EVERY != 0:
		return
	var finds := _place.finds.all()
	if laid.size() == finds.size():
		set_physics_process(false)
		return
	var near := _place.tuning.loot_within
	for i in finds.size():
		if i not in laid and _somebody_within(finds[i].global_position, near):
			lay(i)


## Host: the loot of that find, now. The same for a seed, whenever it is laid.
func lay(number: int) -> void:
	if number in laid:
		return
	laid.append(number)
	var spots := _place.finds.all()[number].spots()
	var hints: Array[StringName] = []
	for spot: FindSpot in spots:
		hints.append(spot.suits)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([_place.the_seed, &"loot", number])
	var found := Things.LOOT.fill(hints, dice)
	for i in spots.size():
		if found[i] != &"":
			_place.things.put_out(found[i], spots[i].global_transform.translated(Vector3.UP * 0.03))


func _somebody_within(at: Vector3, metres: float) -> bool:
	if _place.truck.global_position.distance_to(at) < metres:
		return true
	for player: Player in _place.players.of_id.values():
		if player.global_position.distance_to(at) < metres:
			return true
	return false


func _on_cash(cash: int) -> void:
	if cash > _cash:
		_place.hud.say("$%d for the wad." % (cash - _cash))
	_cash = cash
