class_name MenuCrew
extends Node3D
## The crew sitting about on the parked truck: one Figure for everybody who is here, each in his slot's place, dressed like
## his Player. Friends who come appear in the free places.

var figures: Dictionary[int, Figure] = {}     ## by NetPlayer.id

var _truck: Truck
var _players: Players
var _tuning: MenuTuning
var _slots: Dictionary[int, int] = {}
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
	_slots[id] = player.slot
	player.dressed.connect(_dress.bind(id))


func remove(id: int) -> void:
	if figures.has(id):
		figures[id].queue_free()
		figures.erase(id)


## Where somebody's feet are, seen from the truck.
func place_of(id: int) -> Transform3D:
	return _tuning.place(_slots[id])


## They get up, each to where his player stands (seen from the truck), and are there after these seconds.
func stand_up(seconds: float) -> void:
	_up_in = seconds
	for id: int in figures:
		figures[id].stand()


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
	var slot := _slots[id]
	var place := _tuning.place(slot)
	figure.stand_on(_truck.shown_transform(), Transform3D(Basis.IDENTITY, Deck.origin_of(_truck)))
	place.origin = place.origin.lerp(_tuning.stands[slot], smoothstep(0.0, 1.0, _up))
	if _tuning.cushion[slot] >= 0.0 and _up_in == 0.0:
		figure.sit(_tuning.cushion[slot])
	figure.lean = Vector2(0.0, _tuning.leans[slot] * (1.0 - _up))
	figure.loudness = Net.voice.loudness_of(id)
	figure.pose(place.origin, place.basis.get_euler().y, Vector3.ZERO, delta)
