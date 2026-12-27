class_name Truck
extends Ride
## The truck: a Ride with an engine, seats and something to hitch a trailer to (a Marker3D "Hitch"). Its left is the
## driver's side. It is moved by the machine of whoever drives it (at once, for him), and by the host when nobody does; a
## hitched trailer goes along with it. Riders and loose things are Travellers: traveller.put_on(truck, spot).

const GROUP := &"the_truck"

@export var tuning: TruckTuning = preload("res://truck/truck_tuning.tres")

var handbrake_on := false           ## left pulled: nobody drives it, and it stood still
var script_controls: TruckControls  ## tests and demos: these drive it instead of whoever sits in it
var trailer: Trailer = null         ## what is hitched to it (Trailer sets it)
var drive: TruckDrive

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


## Another machine moves it from now on. Said on every machine.
func hand_to(player_id: int) -> void:
	synced.hand_over(player_id)
	if trailer != null:
		trailer.synced.hand_over(player_id)


func _roll(delta: float) -> void:
	drive.step(delta, _who_drives())


func _who_drives() -> TruckControls:
	if script_controls != null:
		return script_controls
	_controls.clear()
	seats.fill_in(_controls)
	_controls.handbrake = _controls.handbrake or handbrake_on
	return _controls
