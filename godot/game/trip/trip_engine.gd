class_name TripEngine
extends Node
## Gas, as the truck feels it: with an empty tank, or the run over, its engine is off (and people can push it).

var _place: TripPlace


func setup(place: TripPlace) -> void:
	_place = place
	place.run.ended.connect(func(_ending: RunEnding) -> void: place.truck.handbrake_on = true)
	if Net.is_host():
		for ride: Ride in [place.truck, place.trailer]:
			ride.parts.lost.connect(place.run.part_lost)
			ride.parts.fitted.connect(place.run.part_fitted)
		place.run.truck_changed.connect(_switch)
		place.run.ended.connect(func(_ending: RunEnding) -> void: _switch())
		_switch()


func _switch() -> void:
	_place.truck.set_engine(_place.run.truck.engine_runs() and not _place.run.is_over())
	_place.truck.set_coughs(_place.run.truck.coughs() and not _place.run.is_over())
