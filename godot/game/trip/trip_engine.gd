class_name TripEngine
extends Node
## Gas, heat and damage, as the truck feels them: with an empty tank, a boiled engine, or the run over, its engine is off (and
## people can push it). And the other way: what it crashes into, which tears
## at the cage's straps too.

var _place: TripPlace


func setup(place: TripPlace) -> void:
	_place = place
	place.run.ended.connect(func(_ending: RunEnding) -> void: place.truck.handbrake_on = true)
	if Net.is_host():
		place.truck.crashed.connect(func(speed: float) -> void:
			place.run.hit_truck(speed)
			place.run.jolt_cage(speed))
		place.trailer.crashed.connect(func(speed: float) -> void: place.run.jolt_cage(speed))
		place.run.truck_changed.connect(_switch)
		place.run.ended.connect(func(_ending: RunEnding) -> void: _switch())
		_switch()


func _switch() -> void:
	_place.truck.set_engine(_place.run.truck.engine_runs() and not _place.run.is_over())
