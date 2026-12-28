class_name TripDay
extends Node
## The sun is the clock: the air shows the run's day on every machine, the truck's light comes on towards dusk, and at nightfall
## the buyer's plane leaves. The rules decide (Run.day(), night_fell); nothing here counts time.

var _place: TripPlace
var _air: DesertAir
var _dark := false
var _said := 0                       ## of trip_tuning's `day_says`, how many have been said


func setup(place: TripPlace) -> void:
	_place = place
	_air = place.get_node(^"Air") as DesertAir
	place.run.changed.connect(_show)
	place.run.night_fell.connect(_on_night)
	_show()


func _show() -> void:
	var day := _place.run.day()
	_air.day = day
	var dark := day >= _place.tuning.lights_from
	if dark != _dark:
		_dark = dark
		_place.truck.lights(dark)
		_place.finds.lights(dark)                    # (every find shows its lamp, so each is seen from the road)
	var says := _place.tuning.day_says
	while _said < says.size() and day >= (says.keys()[_said] as float):
		if not _place.run.is_over():
			_place.hud.say(says.values()[_said] as String)
		_said += 1


func _on_night() -> void:
	if Net.is_host():
		_place.stops[-1].plane_leaves()
