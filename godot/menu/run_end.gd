class_name RunEnd
extends Node
## What everybody sees when the run is over: the results, and the crew lined up behind them
## for their photo. After a run that failed they stand there without what they lost.

signal line_came(last: bool)             ## a line of the results is there to read
signal photo_landed

const RESULTS := preload("res://ui/screens/results_screen.tscn")
const SNAPSHOT := preload("res://menu/snapshot.tscn")
const HOLDS_STILL := 1.8                 ## seconds before the flash: the rig has settled, the lines are read

var results: ResultsScreen
var photo: GroupPhoto


func begin(place: TripPlace, ending: RunEnding) -> void:
	photo = GroupPhoto.line_up(place, ending)
	place.hud.hud.hide()
	results = RESULTS.instantiate() as ResultsScreen
	add_child(results)
	results.line_came.connect(line_came.emit)
	var host: NetPlayer = Net.players.get(Net.HOST)
	results.show_ending(ending, Net.is_host(), host.name if host != null else "The host")
	results.again.connect(App.drive_again)
	results.leave.connect(App.to_menu)
	await get_tree().create_timer(HOLDS_STILL, true, true).timeout
	var picture := await photo.take()
	photo.flinch()
	var snapshot := SNAPSHOT.instantiate() as Snapshot
	results.get_node(^"Root").add_child(snapshot)
	snapshot.landed.connect(photo_landed.emit)
	snapshot.show_picture(picture, ending.rank if ending.is_delivered() else ResultsScreen.title_of(ending))
