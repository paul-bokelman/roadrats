class_name TripHood
extends Node3D
## What is poured into the truck: gas into the filler, water into the radiator. A whole can of the shop's is what the rules
## call a can, and part of one so much less. And the steam that comes out.

const FLUSH := 0.25                  ## seconds between two reports to the rules
## What is poured, out of which thing, at which mark of the truck's look, and where that is if a truck has none.
const GAS := &"gas"
const WATER := &"water"
const FILLER := Vector3(-1.2, 0.8, 0.0)
const RADIATOR := Vector3(0.0, 1.3, 3.2)

var filler: Socket
var radiator: Socket

var _place: TripPlace
var _poured: Dictionary[StringName, float] = {GAS: 0.0, WATER: 0.0}      ## host: shares of a full can, not yet reported
var _since := 0.0

@onready var _steam: CPUParticles3D = $Steam


func setup(place: TripPlace) -> void:
	_place = place
	filler = _socket(GAS, &"gas_can", "fuel_filler", FILLER)
	radiator = _socket(WATER, &"water_jug", "radiator_cap", RADIATOR)
	place.run.truck_changed.connect(_show)
	_show()


func _socket(what: StringName, out_of: StringName, mark: String, otherwise: Vector3) -> Socket:
	var made := Socket.new()
	made.name = "Takes%s" % String(what).capitalize()
	made.drinks = what
	_place.truck.add_child(made)
	var at := TripStart.mark_of(_place.truck, mark).origin
	made.position = at if at.is_finite() else otherwise
	var whole := (Content.find(&"thing", out_of) as ThingDef).amount
	made.poured.connect(func(litres: float, _by: Player) -> void: _poured[what] += litres / whole)
	return made


func _physics_process(delta: float) -> void:
	_since += delta
	if _place == null or not Net.is_host() or _since < FLUSH:
		return
	_since = 0.0
	if _poured[GAS] > 0.0:
		_place.run.pour_can(_poured[GAS])
		_poured[GAS] = 0.0
	if _poured[WATER] > 0.0:
		_place.run.pour_water(_poured[WATER])
		_poured[WATER] = 0.0


func _process(_delta: float) -> void:
	if _place != null and _steam.emitting:
		_steam.global_position = _place.truck.shown_transform() * radiator.position


func _show() -> void:
	_steam.emitting = _place.run.truck.is_steaming()
