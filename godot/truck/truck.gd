class_name Truck
extends Ride
## The truck: a Ride with an engine, seats and something to hitch a trailer to (a Marker3D "Hitch"). Its left is the
## driver's side. It is moved by the machine of whoever drives it (at once, for him), and by the host when nobody does; a
## hitched trailer goes along with it. Riders and loose things are Travellers: traveller.put_on(truck, spot).

signal engine_turned(on: bool)       ## these three on every machine, when it really changes
signal horn(on: bool)
signal handbrake_pulled(on: bool)
signal coughed()                     ## on every machine: the engine stumbles, the tank is nearly dry

const GROUP := &"the_truck"
const HORN := 1                      ## bits of what is sent
const HANDBRAKE := 2

@export var tuning: TruckTuning = preload("res://truck/truck_tuning.tres")

var engine_on := true               ## off: the pedal does nothing, and people can push it (set_engine)
var load := 0.0                     ## how hard the engine works, 0 to 1: known on every machine
var horn_is_on := false
var handbrake_is_pulled := false    ## by whoever drives or sits beside him, or left on
var handbrake_on := false           ## left pulled: nobody drives it, and it stood still
var script_controls: TruckControls  ## tests and demos: these drive it instead of whoever sits in it
var trailer: Trailer = null         ## what is hitched to it (Trailer sets it)
var drive: TruckDrive
var coughs := false                 ## the tank is nearly dry: the engine stumbles (set_coughs)
var stumbles := false               ## right now it gives nothing
var lit := false                    ## its one headlight that works (lights)

var _cough := 0.0                   ## seconds until it stumbles, or picks up again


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
	set_process_internal(false)
	Net.player_ready.connect(func(id: int) -> void:
		Net.tell(id, self, &"turn_engine", [engine_on])
		if Net.is_host() and coughs:
			Net.tell(id, self, &"turn_coughs", [true]))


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
	if on != engine_on:
		engine_on = on
		engine_turned.emit(on)


## Every machine: the headlight on or off.
func lights(on: bool) -> void:
	lit = on
	look.light(on)
	if trailer != null:
		trailer.look.light(on)


## Host: the tank is nearly dry, or filled again.
func set_coughs(on: bool) -> void:
	if on != coughs:
		Net.tell_all(self, &"turn_coughs", [on])


func turn_coughs(on: bool) -> void:
	coughs = on
	stumbles = false
	_cough = tuning.cough_every.x
	set_process_internal(on)


## How loud the engine is: more with no hood over it.
func engine_loud() -> float:
	return 1.0 if parts.is_on(&"hood") else tuning.bare_engine


## Each machine stumbles for itself: what is heard is its own, what jerks is the driver's.
func _notification(what: int) -> void:
	if what != NOTIFICATION_INTERNAL_PROCESS or not coughs or not engine_on:
		return
	_cough -= get_process_delta_time()
	if _cough > 0.0:
		return
	stumbles = not stumbles
	_cough = tuning.cough_lasts if stumbles else randf_range(tuning.cough_every.x, tuning.cough_every.y)
	if stumbles:
		coughed.emit()


func pushed_as() -> Array[Ride]:
	if engine_on and drive.bogged < tuning.bogged_from:
		return []
	if trailer == null:
		return [self]
	return [self, trailer]


func _show_cab(honks: bool, held: bool) -> void:
	if honks != horn_is_on:
		horn_is_on = honks
		horn.emit(honks)
	if held != handbrake_is_pulled:
		handbrake_is_pulled = held
		handbrake_pulled.emit(held)


func _roll(delta: float) -> void:
	var controls := _who_drives()
	drive.step(delta, controls)
	load = drive.works
	_show_cab(controls.horn, controls.handbrake)


func net_state() -> Array:
	return super() + [snappedf(load, 0.05), (HORN if horn_is_on else 0) | (HANDBRAKE if handbrake_is_pulled else 0)]


func net_apply(state: Array) -> void:
	super(state)
	load = state[6]
	var cab := state[7] as int
	_show_cab(cab & HORN != 0, cab & HANDBRAKE != 0)


func _who_drives() -> TruckControls:
	if script_controls != null:
		return script_controls
	_controls.clear()
	seats.fill_in(_controls)
	_controls.handbrake = _controls.handbrake or handbrake_on
	return _controls


func works() -> float:
	return load if engine_on and not stumbles else 0.0
