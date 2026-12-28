class_name TripEnding
extends Node
## The run is over: the results and the group photo (menu/run_end.gd), for everybody. The host drives again,
## and all go with him.

const WAIT := 1.5                    ## seconds to see it happen first
const LOOKS := 10.0                  ## at most, for the buyer to look at the statue: somebody may floor him on the way

var board: ResultsScreen = null

var _place: TripPlace
var _content := false                ## the buyer has seen it


func setup(place: TripPlace) -> void:
	_place = place
	place.run.ended.connect(_on_ended)


func _on_ended(ending: RunEnding) -> void:
	if ending.is_delivered():
		await _buyer_looks()
	else:
		await get_tree().create_timer(WAIT, false, true).timeout
	if not is_inside_tree() or board != null:
		return
	var end := RunEnd.new()
	end.name = "End"
	add_child(end)
	end.begin(_place, ending)
	board = end.results


func _buyer_looks() -> void:
	var keepers := _place.get_node(^"Keepers") as Keepers
	keepers.buyer_content.connect(func() -> void: _content = true, CONNECT_ONE_SHOT)
	var left := LOOKS
	while left > 0.0 and not _content:
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
