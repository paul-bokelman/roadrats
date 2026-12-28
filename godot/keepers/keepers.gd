class_name Keepers
extends Node3D
## The keepers of a run: one at every stop with a KEEPER mark, the buyer among them. The host tells them who paid, who stole
## and that the cargo is delivered; everybody else only sees them.

signal buyer_content                ## on every machine: he has looked at the cargo, about 8 s after the delivery
signal mumbled(keeper: Keeper, angry: bool)      ## on every machine: he says something (keeper.kind, keeper.mouth())

const PAYS_WITHIN := 25.0           ## metres: also who fills up at the pump

var of_stop: Dictionary[int, Keeper] = {}

var _place: TripPlace
var _cash := 0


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
		_place.run.keeper_angered.connect(_on_angered)
		_place.run.stage_changed.connect(_on_stage)
		_cash = _place.run.cash
		_place.run.cash_changed.connect(_on_cash)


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


## While the rules say it, the thief is still using what he takes.
func _on_angered(stop: int) -> void:
	for player: Player in Player.everyone:
		if player.steals and of_stop.has(stop):
			of_stop[stop].mind.anger_at(player)
			return


func _on_stage(stage: Run.Stage) -> void:
	var last := _place.stops.size() - 1
	if stage != Run.Stage.DELIVERED or not of_stop.has(last):
		return
	var photo := _place.stops[last].spots(StopSpot.PHOTO)
	var beside := photo[-1].global_transform.translated_local(Vector3.LEFT * Keeper.TUNING.aside)
	of_stop[last].mind.receive(_place.cargo, beside)
