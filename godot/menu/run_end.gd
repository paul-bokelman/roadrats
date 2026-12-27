class_name RunEnd
extends Node
## What everybody sees when the run is over: the results, and after a delivery the crew lined up behind them and their photo.

const RESULTS := preload("res://ui/screens/results_screen.tscn")
const SNAPSHOT := preload("res://menu/snapshot.tscn")
const HOLDS_STILL := 1.8                 ## seconds before the flash: the rig has settled, the lines are read

var results: ResultsScreen
var photo: GroupPhoto                    ## null: nothing was delivered


func begin(place: TripPlace, ending: RunEnding) -> void:
	if ending.is_delivered():
		photo = GroupPhoto.line_up(place)
	place.hud.hud.hide()
	results = RESULTS.instantiate() as ResultsScreen
	add_child(results)
	var host: NetPlayer = Net.players.get(Net.HOST)
	results.show_ending(ending, Net.is_host(), host.name if host != null else "The host")
	results.again.connect(App.drive_again)
	results.leave.connect(App.to_menu)
	if photo == null:
		return
	await get_tree().create_timer(HOLDS_STILL, true, true).timeout
	var picture := await photo.take()
	photo.flinch()
	var snapshot := SNAPSHOT.instantiate() as Snapshot
	results.get_node(^"Root").add_child(snapshot)
	snapshot.show_picture(picture, ending.rank)
