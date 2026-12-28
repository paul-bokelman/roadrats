class_name Bridge
extends Node3D
## The rickety bridge over the ravine, barely wider than the rig. The host decides which planks give (BridgeStrain) and tells
## it; how far it sways every machine works out from where it sees the rig. Slow and straight it holds.
## Its origin is the middle of the gap, +Z the way the run goes.

signal plank_broke(at: Vector3)             ## on every machine, for each plank
signal groaned(amount: float)               ## the load on it changed a good deal: 0 to 1, how heavy it is now
signal gate_hit(body: Node)                 ## host tells all: somebody on a roof met the beam

const T: EventsTuning = preload("res://events/events_tuning.tres")
const PLAN: BridgePlan = preload("res://events/look/bridge_plan.tres")
const GROANS_FROM := 0.22                   ## of a change in the load
const GROANS_EVERY := 0.8                   ## seconds
const RIG := 2800.0                         ## kilos: the whole load
const BEAM_LOW := 3.62
const HIT_EVERY := 2.0                      ## seconds, the same one
const STILL := 0.0004                       ## radians: too little to draw it again

var angle := 0.0                            ## how far its middle leans now
var broken := PackedInt32Array()            ## rows

var _truck: Truck
var _trailer: Trailer
var _deck := BridgeDeck.new()
var _look := BridgeLook.new()
var _strain: BridgeStrain
var _rows: Array[PackedInt32Array] = PLAN.rows()
var _speed := 0.0                           ## of the lean
var _beat := 0.0
var _load := 0.0
var _groaned_at := 0.0
var _groan_wait := 0.0
var _drawn := 0.0
var _hits: Dictionary[int, float] = {}


func setup(desert: Desert, truck: Truck, trailer: Trailer) -> void:
	_truck = truck
	_trailer = trailer
	var slot := desert.road.slot(&"ravine")
	var from := desert.road.at(slot.from).origin
	var to := desert.road.at(slot.to).origin
	global_transform = Transform3D(Basis.looking_at(from - to), (from + to) * 0.5)
	_deck.lay(PLAN)
	add_child(_deck)
	add_child(_look)
	var by := global_transform * BridgeLook.SIGN_AT
	_look.setup(PLAN, desert.land.height(by.x, by.z) - by.y)
	_strain = BridgeStrain.new(PLAN, desert.road.seed_)
	process_physics_priority = -5           # (before the rides feel for it)
	set_physics_process(false)
	Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"had_broken", [Array(broken)]))


func set_awake(awake: bool) -> void:
	if awake != is_physics_processing():
		set_physics_process(awake)


func is_awake() -> bool:
	return is_physics_processing()


## Host: these rows give.
func give(rows: Array) -> void:
	if not rows.is_empty():
		Net.tell_all(self, &"breaks", [rows])


func breaks(rows: Array) -> void:
	for row: int in rows:
		_open(row, false)


func had_broken(rows: Array) -> void:
	for row: int in rows:
		_open(row, true)


func _open(row: int, quietly: bool) -> void:
	if row in broken:
		return
	broken.append(row)
	_deck.open(row)
	_strain.bears[row] = 0.0
	for i: int in _rows[row]:
		_look.drop(i, quietly)
	if not quietly and not _rows[row].is_empty():
		var at := global_transform * Vector3(0.0, BridgePlan.height(BridgePlan.row_z(row)), BridgePlan.row_z(row))
		plank_broke.emit(at)
		DustPuff.burst(self, at, 0.5)
	for beside: int in [row - 1, row + 1]:           # (where no plank was, it goes with the one beside it; the door goes whole)
		if beside >= 0 and beside < _rows.size() and (_rows[beside].is_empty() or _rows[beside] == _rows[row]):
			_open(beside, true)


func _physics_process(delta: float) -> void:
	_sway(delta)
	if Net.is_host():
		give(Array(_strain.step(delta, global_transform, _truck, _trailer)))
		_mind_the_beam(delta)


func _process(_delta: float) -> void:
	if absf(angle - _drawn) > STILL:
		_drawn = angle
		_look.lean(angle)


## A swing that leans to where the weight is, and that speed keeps going.
func _sway(delta: float) -> void:
	var into := global_transform.affine_inverse()
	var leans := 0.0
	var hurry := 0.0
	var weighs := 0.0
	for ride: Ride in [_truck, _trailer]:
		if ride == null:
			continue
		var at := into * ride.global_position
		if absf(at.z) > BridgePlan.SPAN * 0.5 or absf(at.x) > 3.0 or absf(at.y) > 4.0:
			continue
		var share := ride.mass / RIG * BridgePlan.hang(at.z)
		weighs += share
		leans -= at.x * share * T.sway_lean
		hurry += ride.velocity.length() * share * T.sway_speed
	for player: Player in Player.everyone:
		var at := into * player.global_position
		if player.ride == null and absf(at.z) < BridgePlan.SPAN * 0.5 and absf(at.x) < 2.0 and absf(at.y) < 3.0:
			hurry += player.true_velocity().length() * 0.05 * T.sway_speed
			weighs += 0.03
	_beat = fposmod(_beat + T.sway_beat * delta, TAU)
	_speed += ((leans - angle) * T.sway_beat * T.sway_beat - 2.0 * T.sway_calms * T.sway_beat * _speed + hurry * sin(_beat)) * delta
	angle = clampf(angle + _speed * delta, -T.sway_most, T.sway_most)
	if absf(angle) > STILL or absf(_speed) > STILL:
		_deck.lean(angle)
	_load = lerpf(_load, clampf(weighs + absf(angle) * 3.0, 0.0, 1.0), 1.0 - exp(-delta * 6.0))
	_groan_wait -= delta
	if _groan_wait <= 0.0 and absf(_load - _groaned_at) > GROANS_FROM:
		_groan_wait = GROANS_EVERY
		_groaned_at = _load
		groaned.emit(_load)


## The beam is solid, so whoever stands on the cab knocks himself over on it (PlayerMovement): here it is only noticed.
func _mind_the_beam(delta: float) -> void:
	for id: int in _hits.keys():
		_hits[id] -= delta
		if _hits[id] <= 0.0:
			_hits.erase(id)
	if absf(_truck.forward_speed()) < 1.0 or not _is_by_a_gate():
		return
	for player: Player in Player.everyone:
		var id := player.get_instance_id()
		var at := global_transform.affine_inverse() * player.global_position
		if player.seat == null and not _hits.has(id) and absf(absf(at.z) - BridgeDeck.BEAM_AT.z) < 0.6 \
				and at.y < BridgeDeck.BEAM_AT.y and at.y + player.body_height() > BEAM_LOW:
			_hits[id] = HIT_EVERY
			Net.tell_all(self, &"beam_hit", [player])


func _is_by_a_gate() -> bool:
	return absf(absf((global_transform.affine_inverse() * _truck.global_position).z) - BridgeDeck.BEAM_AT.z) < 9.0


func beam_hit(player: Player) -> void:
	gate_hit.emit(player)
