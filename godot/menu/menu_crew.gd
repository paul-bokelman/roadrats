class_name MenuCrew
extends Node3D
## The crew lounging on the parked rig: one Figure for everybody who is here, dressed like his Player. Each has his slot's place,
## but on his own screen everybody has the nearest one, and who would sit there has his.

var figures: Dictionary[int, Figure] = {}     ## by NetPlayer.id

var _truck: Truck
var _players: Players
var _tuning: MenuTuning
var _slots: Dictionary[int, int] = {}
var _only := 0                        ## show_only
var _up := 0.0                        ## 0: they sit, 1: they have got up
var _up_in := 0.0


func setup(truck: Truck, players: Players, tuning: MenuTuning) -> void:
	_truck = truck
	_players = players
	_tuning = tuning
	for id: int in players.of_id:
		add(id)


func add(id: int) -> void:
	if figures.has(id) or not _players.of_id.has(id):
		return
	var player := _players.of_id[id]
	var figure := Figure.create(player.outfit)
	add_child(figure)
	figures[id] = figure
	figure.visible = _only in [0, id]
	_slots[id] = player.slot
	player.dressed.connect(_dress.bind(id))


func remove(id: int) -> void:
	if figures.has(id):
		figures[id].queue_free()
		figures.erase(id)


## Where somebody's feet are, seen from the truck.
func place_of(id: int) -> Transform3D:
	return _tuning.place(_which(id))


## How high he sits over that; -1: he stands.
func cushion_of(id: int) -> float:
	return _tuning.cushion[_which(id)]


## While he dresses the others aren't in the picture. 0: everybody is seen.
func show_only(id: int) -> void:
	_only = id
	for each: int in figures:
		figures[each].visible = id in [0, each]


func _which(id: int) -> int:
	var mine := Net.me().slot
	if id == Net.my_id():
		return 0
	return mine if _slots[id] == 0 else _slots[id]


## They get up, each to where his player stands (seen from the truck), and are there after these seconds.
func stand_up(seconds: float) -> void:
	_up_in = seconds
	for id: int in figures:
		figures[id].lounge(FigureLounge.Pose.NONE)


func _dress(id: int) -> void:
	if figures.has(id):
		figures[id].wear(_players.of_id[id].outfit)


func _process(delta: float) -> void:
	if _up_in > 0.0:
		_up = move_toward(_up, 1.0, delta / _up_in)
	for id: int in figures:
		_show(id, delta)


func _show(id: int, delta: float) -> void:
	var figure := figures[id]
	var place := place_of(id)
	figure.stand_on(_truck.shown_transform(), Transform3D(Basis.IDENTITY, Deck.origin_of(_truck)))
	if _up_in == 0.0:
		figure.lounge(_tuning.poses[_which(id)], cushion_of(id))
	else:
		place.origin = place.origin.lerp(_tuning.stands[_slots[id]], smoothstep(0.0, 1.0, _up)) + Vector3.UP * _tuning.hops * sin(PI * _up)
	figure.loudness = Net.voice.loudness_of(id)
	figure.pose(place.origin, place.basis.get_euler().y, Vector3.ZERO, delta)
