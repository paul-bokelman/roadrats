class_name TripEnding
extends Node
## The run is over: a plain board with how it went, for everybody. The host drives again, and all go with him.

const BOARD := preload("res://game/trip/results_board.tscn")
const WAIT := 1.5                    ## seconds to see it happen first

var board: ResultsBoard = null


func setup(place: TripPlace) -> void:
	place.run.ended.connect(_on_ended)


func _on_ended(ending: RunEnding) -> void:
	await get_tree().create_timer(WAIT, false, true).timeout
	if not is_inside_tree() or board != null:
		return
	board = BOARD.instantiate() as ResultsBoard
	add_child(board)
	board.show_ending(ending, Net.is_host())
	board.again.connect(App.drive_again)
	board.leave.connect(App.to_menu)
