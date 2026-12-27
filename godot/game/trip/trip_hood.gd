class_name TripHood
extends Node3D
## The truck's hood: where a gas can and water go in, and where steam comes out.

const OUT := Vector3(0.0, 1.5, 2.6)          ## where the steam comes from, seen from the truck

var _place: TripPlace
var _use: Interactable

@onready var _steam: CPUParticles3D = $Steam


func setup(place: TripPlace) -> void:
	_place = place
	var hood := place.truck.find_child("Hood") as Node3D
	_use = place.uses.offer(hood, hood, _pour)
	place.hands.changed.connect(_say)
	place.run.truck_changed.connect(_show)
	_say()
	_show()


func _process(_delta: float) -> void:
	if _place != null and _steam.emitting:
		_steam.global_position = _place.truck.shown_transform() * OUT


func _say() -> void:
	match _place.hands.item(_place.players.me()):
		&"can": _use.prompt = "Pour in the gas"
		TripHands.WATER: _use.prompt = "Pour in the water"
		_: _use.prompt = ""


func _show() -> void:
	_steam.emitting = _place.run.truck.is_steaming()


func _pour(by: Player, _other: bool) -> void:
	var poured := false
	match _place.hands.item(by):
		&"can": poured = _place.run.pour_can()
		TripHands.WATER: poured = _place.run.pour_water()
		_: return
	if poured:
		_place.hands.take(by)
	else:
		_place.hud.tell(by, "It needs none.")
