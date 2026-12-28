class_name Keepers
extends Node3D
## The keepers of a run: one at every stop with a KEEPER mark, the buyer among them. The host tells them who paid and that
## the cargo is delivered, and they see for themselves who steals, hits them and breaks their things; everybody else only
## sees them.
##   keepers.anger(stop, by)            host: he is angry at this one from now on, and sells nothing any more
##   keepers.sells(stop)                host: false once he has been angered
##   keepers.saw(stop, who)             host: does he see this one right now
##   keepers.buyer_looks_at(place)      host: the buyer walks there, looks it over, nods (buyer_content) and steps aside

signal buyer_content                ## on every machine: he has looked at the cargo, about 8 s after the delivery
signal mumbled(keeper: Keeper, angry: bool)      ## on every machine: he says something (keeper.kind, keeper.mouth())

const PAYS_WITHIN := 25.0           ## metres: also who fills up at the pump

var of_stop: Dictionary[int, Keeper] = {}

var _place: TripPlace
var _cash := 0
var _stolen: Array[int] = []        ## by stop: what the rules had counted when he last looked
var _buyer_went := false


static func create(place: TripPlace) -> Keepers:
	var made := Keepers.new()
	made.name = "Keepers"
	made._place = place
	return made


func _ready() -> void:
	for stop in _place.stops.size():
		var mark := _place.stops[stop].spot(StopSpot.KEEPER)
		if mark == null:
			continue
		var keeper := Keeper.create(_place.run.route.stops[stop].kind, mark.global_transform)
		keeper.name = "Keeper%d" % stop
		add_child(keeper)
		keeper.mumbled.connect(func(angry: bool) -> void: mumbled.emit(keeper, angry))
		keeper.content.connect(buyer_content.emit)
		of_stop[stop] = keeper
		if Net.is_host():
			keeper.wake(_place, stop)
	if Net.is_host():
		_stolen = _place.run.stolen.duplicate()
		_place.run.changed.connect(_on_changed)
		_place.run.stage_changed.connect(_on_stage)
		_cash = _place.run.cash
		_place.run.cash_changed.connect(_on_cash)
		_place.things.broke.connect(_on_broke)
		for stop: int in of_stop:
			_place.stops[stop].pump_blew.connect(_on_pump_blew.bind(stop))
			_place.stops[stop].wreck_fell.connect(_on_wreck_fell.bind(stop))
			_place.stops[stop].bell_rang.connect(func(_at: Vector3) -> void: of_stop[stop].mind.hears())


## The shared cash is less, and somebody stands before a keeper: he was paid.
func _on_cash(cash: int) -> void:
	var paid := cash < _cash
	_cash = cash
	if not paid:
		return
	for stop: int in of_stop:
		var by := of_stop[stop].mind.nearest(PAYS_WITHIN)
		if by != null:
			_sold.call_deferred(stop, by)              # (once he has it in his hands)
			return


func _sold(stop: int, by: Player) -> void:
	var what := _place.truck.global_position + Vector3.UP
	for hold: HandsHold in Hands.of(by).holds:
		if hold.thing != null:
			what = hold.thing.middle()
	of_stop[stop].mind.paid(by, what)


## Host: somebody wanted to pay, where he had stolen.
func refused(stop: int, by: Player) -> void:
	if of_stop.has(stop):
		of_stop[stop].mind.refuses(by)


## Host: the keeper there is angry at this one (null: at nobody he could go after): he shouts, comes with the broom, and
## sells nothing for the rest of the run. The one way a keeper gets angry, whatever the reason.
func anger(stop: int, by: Player = null) -> void:
	if not of_stop.has(stop):
		return
	_place.run.anger(stop)                       # (the rules sell nothing there from now on)
	of_stop[stop].mind.notice(by)


## Host: does he still sell?
func sells(stop: int) -> bool:
	return not _place.run.is_angry(stop)


## Host: is this one before the keeper's eyes right now (he looks that way, near enough, and no wall between)?
func saw(stop: int, who: Player) -> bool:
	return of_stop.has(stop) and of_stop[stop].mind.sees(who)


## Host: the buyer walks to this place in the world, looks over what stands there, nods and goes to stand by the photo.
func buyer_looks_at(place: Vector3) -> void:
	var last := _place.stops.size() - 1
	if _buyer_went or not of_stop.has(last):
		return
	_buyer_went = true
	var photo := _place.stops[last].spots(StopSpot.PHOTO)
	var beside := photo[-1].global_transform.translated_local(Vector3.LEFT * Keeper.TUNING.aside)
	of_stop[last].mind.receive(place, beside)


## The rules have counted something taken without paying; while they say so, the thief is still using what he takes.
## Seen, the keeper is angry at once. Unseen, he only minds if he later sees it in the thief's hands.
func _on_changed() -> void:
	var stolen := _place.run.stolen
	for stop: int in mini(stolen.size(), _stolen.size()):
		if stolen[stop] <= _stolen[stop]:
			continue
		_stolen[stop] = stolen[stop]
		for player: Player in Player.everyone:
			if player.steals and of_stop.has(stop):
				if saw(stop, player):
					anger(stop, player)
				else:
					of_stop[stop].mind.eyes.suspect.call_deferred(player)       # (once he has it in his hands)
				break


## Something broke: if it was his, or taken from him, and somebody did it, he minds, seen or not: he heard it.
func _on_broke(thing: Thing, by: Player) -> void:
	if by == null:
		return
	for stop: int in of_stop:
		var mind := of_stop[stop].mind
		if mind.eyes.owns(thing) and mind.map.holds(thing.global_position) and mind.nearest(Keeper.TUNING.wakes) != null:
			anger(stop, by)
			return


## His pump is gone: at whoever drove into it, or whoever is nearest, for as long as they stay.
func _on_pump_blew(_at: Vector3, stop: int) -> void:
	var mind := of_stop[stop].mind
	mind.furious = true
	mind.fury = Keeper.TUNING.fury_most
	var driver := _place.truck.seats.driver() if _place.truck != null else null
	anger(stop, driver if driver != null else mind.nearest(Keeper.TUNING.wakes))


## The wreck is off his sign: at whoever drove into the pole, or whoever is nearest.
func _on_wreck_fell(_at: Vector3, stop: int) -> void:
	var driver := _place.truck.seats.driver() if _place.truck != null else null
	anger(stop, driver if driver != null else of_stop[stop].mind.nearest(Keeper.TUNING.wakes))


func _on_stage(stage: Run.Stage) -> void:
	if stage == Run.Stage.DELIVERED:
		buyer_looks_at(_place.cargo.global_position)
