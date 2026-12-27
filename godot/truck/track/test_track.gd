class_name TestTrack
extends Node3D
## Somewhere to try the truck and its riders: godot --path godot res://truck/track/test_track.tscn
## `-- --drive`: a script drives. Esc: the mouse back.

@onready var road: TrackRoad = $Road
@onready var truck: Truck = $Truck
@onready var players: Players = $Players
@onready var box: LooseThing = $HeavyBox

var driver: ScriptedDriver


func _ready() -> void:
	truck.put_at(road.spot(20.0, 0.02))
	if Net.is_host():
		box.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.0, truck.deck_height + 0.01, -0.3)))
	if "--drive" in OS.get_cmdline_user_args():
		drive()


func drive(from := 20.0) -> ScriptedDriver:
	driver = ScriptedDriver.new()
	add_child(driver)
	driver.setup(truck, road, from)
	return driver


## On the deck, looking to where the truck goes. from the middle: to the left, to the front.
func ride(player: Player, left: float, front: float, yaw := PI) -> void:
	player.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(left, truck.deck_height + 0.01, front)))
	player.yaw = yaw


func _unhandled_key_input(event: InputEvent) -> void:
	if (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
