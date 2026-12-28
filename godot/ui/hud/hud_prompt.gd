class_name HudPrompt
extends PanelContainer
## What the buttons would do to the thing you're looking at: one verb each, in marker, a little askew, like a note stuck
## on the windscreen. It stands beside a thing that can be picked up, with its name and price; for anything else, under the
## middle of the screen.

const MOST := 3                         ## lines: its name and two verbs, or three verbs. More is a manual
const UNDER := 0.62                     ## down the screen
const BESIDE := 0.16                    ## metres to the side of the thing's middle
const CLEAR := 30.0                     ## pixels it keeps from the crosshair
const FOLLOW := 22.0                    ## how fast it follows, per second: soft enough that his own walking doesn't shake it

var _thing: Node3D
var _given: Array[UiKeyLine] = []       ## what the game asked for
var _middle := Vector3.ZERO             ## of the thing, in its own space


func _ready() -> void:
	UiLively.askew(self, -1.0)
	set_process(false)
	resized.connect(_place)
	visibility_changed.connect(_place)
	get_viewport().size_changed.connect(_place)


func show_lines(lines: Array[UiKeyLine]) -> void:
	_given = lines
	_fit()
	show()
	reset_size()


## thing: what it stands beside; null: nothing. what: its name; empty: not said. worth: 0: not said.
func name_thing(thing: Node3D, what := "", worth := 0) -> void:
	var price := UiText.money(worth) if worth > 0 else ""
	if thing == _thing and (%What as Label).text == what and (%Worth as Label).text == price:
		return
	(%Thing as Control).visible = not what.is_empty()
	_fit()
	(%What as Label).text = what
	(%Worth as Label).text = price
	reset_size()
	if thing != _thing:
		_thing = thing
		_middle = _middle_of(thing) if thing != null else Vector3.ZERO
		set_process(thing != null)
		_place()


## Its name is a line too.
func _fit() -> void:
	(%Keys as UiKeyList).show_lines(_given.slice(0, MOST - (1 if (%Thing as Control).visible else 0)))


func _process(delta: float) -> void:
	if not is_instance_valid(_thing) or not _thing.is_inside_tree():
		name_thing(null)
	elif visible:
		position = position.lerp(_spot(), 1.0 - exp(-FOLLOW * delta))


func _place() -> void:
	position = _spot()


func _spot() -> Vector2:
	var shown := get_viewport_rect().size
	var camera := get_viewport().get_camera_3d()
	var under := Vector2((shown.x - size.x) * 0.5, shown.y * UNDER)
	if not is_instance_valid(_thing) or camera == null or not _thing.is_inside_tree():
		return under
	var at := _thing.global_transform * _middle
	if camera.is_position_behind(at):
		return under
	var beside := camera.unproject_position(at + camera.global_basis.x * BESIDE) - Vector2(0.0, size.y * 0.5)
	beside.x = maxf(beside.x, shown.x * 0.5 + CLEAR)
	var edge := Vector2.ONE * UiLook.EDGE
	return beside.clamp(edge, (shown - size - edge).max(edge))


static func _middle_of(thing: Node3D) -> Vector3:
	var box := AABB()
	for found: Node in thing.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		var part := thing.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	return box.get_center()
