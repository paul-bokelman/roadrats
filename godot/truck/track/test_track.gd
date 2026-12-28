class_name TestTrack
extends Node3D
## Somewhere to try the truck and its riders: godot --path godot res://truck/track/test_track.tscn
## `-- --drive`: a script drives. `--truck=box`: the one with a room instead of the flat deck. `--alone`: no trailer.
## Esc: the mouse back.

const TRUCKS: Dictionary[String, String] = {"flat": "res://truck/truck.tscn", "box": "res://truck/box_truck.tscn"}

@export var truck_kind := "flat"
@export var tows := true

var truck: Truck
var trailer: Trailer                 ## null: none
var driver: ScriptedDriver
var rough: TrackRough               ## null until somebody wants it (lay_rough)

@onready var road: TrackRoad = $Road
@onready var players: Players = $Players
@onready var box: LooseThing = $HeavyBox


func _enter_tree() -> void:
	for arg: String in OS.get_cmdline_user_args():
		truck_kind = arg.get_slice("=", 1) if arg.begins_with("--truck=") else truck_kind
		tows = tows and arg != "--alone"
	truck = (load(TRUCKS[truck_kind]) as PackedScene).instantiate() as Truck
	add_child(truck)
	if tows:
		trailer = (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
		add_child(trailer)


func _ready() -> void:
	for ride: Ride in [truck, trailer]:
		if ride != null:
			ride.process_priority = -1      # (drawn before who sits in it, as in the game: or at speed his hands trail behind the wheel)
	place(20.0)
	if Net.is_host():
		if trailer != null:
			load_box(trailer)
		else:
			box.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.0, truck.deck_height + 0.01, -0.3)))
	if "--drive" in OS.get_cmdline_user_args():
		drive()


## The truck, with its trailer behind it, on the road there. At this speed, on the machine that moves it.
func place(along: float, speed := 0.0) -> void:
	truck.put_at(road.spot(along, 0.02))
	truck.set_off(road.way(along) * speed)
	if trailer != null:
		trailer.put_behind(truck)
		trailer.set_off(truck.velocity)


## Rough ground beside the track (TrackRough), with soft sand near its end.
func lay_rough() -> TrackRough:
	if rough == null:
		rough = TrackRough.new()
		rough.name = "Rough"
		rough.position = Vector3(60.0, 0.0, 100.0)
		add_child(rough)
		RideWheels.softness = rough.softness
	return rough


func _exit_tree() -> void:
	if rough != null:
		RideWheels.softness = Callable()      # (the next track's wheels must not feel this one's sand)


## The rig on the rough ground, so far along it, at this speed.
func place_rough(along: float, speed := 0.0) -> void:
	lay_rough()
	truck.put_at(rough.spot(along))
	truck.set_off(Vector3.BACK * speed)
	if trailer != null:
		trailer.put_behind(truck)
		trailer.set_off(truck.velocity)


## What keeps the truck on the rough strip at about this speed, for a script: call it every step.
func along_rough(controls: TruckControls, speed: float) -> void:
	var off := truck.global_position.x - rough.global_position.x
	controls.steer = clampf(off * 0.12 + truck.global_basis.z.x * 1.6, -1.0, 1.0)
	controls.go = clampf((speed - truck.forward_speed()) * 0.6, -0.6, 1.0)


## Seen from its middle, on its planks.
func load_box(onto: Ride, left := 0.0, front := 0.0) -> void:
	box.put_on(onto, Transform3D(Basis.IDENTITY, Vector3(left, onto.deck_height + 0.01, front)))


func drive(from := 20.0) -> ScriptedDriver:
	driver = ScriptedDriver.new()
	add_child(driver)
	driver.setup(truck, road, from)
	return driver


## On the deck, looking to where the truck goes. from the middle: to the left, to the front.
func ride(player: Player, left: float, front: float, yaw := PI, onto: Ride = truck) -> void:
	player.put_on(onto, Transform3D(Basis.IDENTITY, Vector3(left, onto.deck_height + 0.01, front)))
	player.yaw = yaw


func _unhandled_key_input(event: InputEvent) -> void:
	if (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
