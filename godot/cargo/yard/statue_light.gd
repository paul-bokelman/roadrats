extends WorldView
## The roped statue on the real rig, standing on the real road under the real air, to judge it by at any time of day
## (tools/shot.sh /abs/out.png res://cargo/yard/statue_light.tscn). The options of world_view.gd, and:
##   --day=0.6    DesertAir.day: 0 midday, 0.6 golden hour, 0.9 dusk, 1 night. The headlight is on from dusk (--dark: it stays off)
##   --view=bed   from the far end of the truck's bed; --view=cab  from the driver's seat, through the window behind him;
##   --view=near  from three metres beside it; --view=hand, --view=face  close to them
##   --off=head,arm_point   with these pieces snapped off

var statue: Statue

var _driver := RoadDriver.new()
var _truck: Truck
var _trailer: Trailer


func _begin() -> void:
	var day := _number("day", 0.0)
	($Air as DesertAir).day = day
	_truck = (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	add_child(_truck)
	_trailer = (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
	add_child(_trailer)
	add_child(_driver)
	_driver.top = 0.0
	_driver.setup(_truck, _trailer, _desert.road, _metres)
	_desert.follow(_truck)
	_truck.lights(day >= DesertAir.DUSK_AT and not _args.has("dark"))
	statue = (load("res://cargo/statue.tscn") as PackedScene).instantiate() as Statue
	statue.name = "Statue"
	add_child(statue)
	var cargo := Cargo.new()
	cargo.name = "Cargo"
	add_child(cargo)
	cargo.setup(null, statue, _trailer)
	cargo.place_roped(2)
	for piece: String in _args.get("off", "").split(",", false):
		statue.show_pieces(["statue_" + piece])
	_speed = 0.0


func _place() -> void:
	if _truck == null:
		return
	var at := statue.shown_transform() * Vector3(0.0, 1.25, 0.0)
	match _args.get("view", "bed"):
		"cab": _camera.look_at_from_position(_truck.shown_transform() * Vector3(0.42, 1.92, 1.25), at)
		"near": _camera.look_at_from_position(statue.shown_transform() * Vector3(-1.6, 1.7, 2.6), at)
		"hand": _camera.look_at_from_position(statue.shown_transform() * Vector3(-1.75, 2.05, 1.55), statue.shown_transform() * Vector3(-0.55, 1.72, 0.5))
		"face": _camera.look_at_from_position(statue.shown_transform() * Vector3(0.5, 1.75, 1.9), statue.shown_transform() * Vector3(0.0, 1.6, 0.0))
		_: _camera.look_at_from_position(_truck.shown_transform() * Vector3(0.3, 2.62, 0.45), at)
