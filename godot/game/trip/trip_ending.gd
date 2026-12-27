class_name TripEnding
extends Node
## The run is over: the results and, after a delivery, the group photo (menu/run_end.gd), for everybody. The host drives again,
## and all go with him.

const WAIT := 1.5                    ## seconds to see it happen first

var board: ResultsScreen = null

var _place: TripPlace


func setup(place: TripPlace) -> void:
	_place = place
	place.run.ended.connect(_on_ended)


func _on_ended(ending: RunEnding) -> void:
	await get_tree().create_timer(WAIT, false, true).timeout
	if not is_inside_tree() or board != null:
		return
	var end := RunEnd.new()
	end.name = "End"
	add_child(end)
	end.begin(_place, ending)
	board = end.results
