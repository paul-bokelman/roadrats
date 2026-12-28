class_name TripHood
extends Node3D
## What is poured into the truck: gas into the filler. A whole can of the shop's is what the rules call a can, and part of one
## so much less.

const FLUSH := 0.25                  ## seconds between two reports to the rules
const GAS := &"gas"
const CAN := &"gas_can"
const MARK := "fuel_filler"          ## of the truck's look
const FILLER := Vector3(-1.2, 0.8, 0.0)      ## where that is if a truck has none

var filler: Socket

var _place: TripPlace
var _poured := 0.0                   ## host: shares of a full can, not yet reported
var _since := 0.0


func setup(place: TripPlace) -> void:
	_place = place
	filler = Socket.new()
	filler.name = "TakesGas"
	filler.drinks = GAS
	place.truck.add_child(filler)
	var at := TripStart.mark_of(place.truck, MARK).origin
	filler.position = at if at.is_finite() else FILLER
	var whole := (Content.find(&"thing", CAN) as ThingDef).amount
	filler.poured.connect(func(litres: float, _by: Player) -> void: _poured += litres / whole)


func _physics_process(delta: float) -> void:
	_since += delta
	if _place == null or not Net.is_host() or _since < FLUSH:
		return
	_since = 0.0
	if _poured > 0.0:
		_place.run.pour_can(_poured)
		_poured = 0.0
