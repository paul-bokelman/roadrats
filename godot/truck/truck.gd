class_name Truck
extends Ride
## The truck: a Ride with an engine, seats and something to hitch a trailer to (a Marker3D "Hitch"). Its left is the
## driver's side. It is moved by the machine of whoever drives it (at once, for him), and by the host when nobody does; a
## hitched trailer goes along with it. Riders and loose things are Travellers: traveller.put_on(truck, spot).

const GROUP := &"the_truck"

@export var tuning: TruckTuning = preload("res://truck/truck_tuning.tres")

var engine_on := true               ## off: the pedal does nothing, and people can push it (set_engine)
var load := 0.0                     ## how hard the engine works, 0 to 1: known on every machine
var handbrake_on := false           ## left pulled: nobody drives it, and it stood still
var script_controls: TruckControls  ## tests and demos: these drive it instead of whoever sits in it
var trailer: Trailer = null         ## what is hitched to it (Trailer sets it)
var drive: TruckDrive

var push := TruckPush.new()

var _controls := TruckControls.new()

@onready var seats: TruckSeats = $Seats
@onready var hitch: Marker3D = $Hitch


## The one truck there is, or null.
static func here(node: Node) -> Truck:
	return node.get_tree().get_first_node_in_group(GROUP) as Truck


func _ready() -> void:
	add_to_group(GROUP)
	process_physics_priority = 1        # (after the network, before the trailer)
	numbers = tuning
	drive = TruckDrive.new(self)
	wheels = drive
	super()
	seats.setup(self)
	add_child(push)
	push.setup(self)
	Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"turn_engine", [engine_on]))


## Another machine moves it from now on. Said on every machine.
func hand_to(player_id: int) -> void:
	synced.hand_over(player_id)
	if trailer != null:
		trailer.synced.hand_over(player_id)


## Host: starts the engine, or cuts it out, for everybody.
func set_engine(on: bool) -> void:
	if on != engine_on:
		Net.tell_all(self, &"turn_engine", [on])


func turn_engine(on: bool) -> void:
	engine_on = on


func _roll(delta: float) -> void:
	drive.step(delta, _who_drives())
	load = drive.works


func net_state() -> Array:
	return super() + [snappedf(load, 0.05)]


func net_apply(state: Array) -> void:
	super(state)
	load = state[6]


func _who_drives() -> TruckControls:
	if script_controls != null:
		return script_controls
	_controls.clear()
	seats.fill_in(_controls)
	_controls.handbrake = _controls.handbrake or handbrake_on
	return _controls
