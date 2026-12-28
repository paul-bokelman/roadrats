class_name UiWorldSign
extends Node3D
## A sign somebody made, standing in the world (the kit's start_sign models): the game's name painted across a board that
## hangs by its last nail between two leaning posts; under it one whitewashed arrow with the one thing to do, pointing at
## the truck; and under that the small choices, each on a scrap of cardboard taped to old boards. The highlighter lies
## over the line that `lit` says. A screen lays its unseen buttons over the lines (rect_of): the words are in the picture,
## not on it. It faces its own +Z and stands on its origin.

const POSTS := preload("res://kit/models/stops/start_sign_posts.glb")      ## what stands (tools/kit/menu_sign.py)
const NAME := preload("res://kit/models/stops/start_sign_name.glb")        ## the board: its origin is its one nail
const PLAY := preload("res://kit/models/stops/start_sign_play.glb")        ## the arrow: its origin is its middle
const SCRAP := preload("res://kit/models/stops/start_sign_scrap.glb")      ## its origin is its middle

const NAIL := Vector3(-1.32, 3.7, 0.05)  ## where the name's board hangs
const BOARD := Rect2(0.12, -0.96, 2.62, 1.1)     ## on that board, from its nail: where the name is painted
const HANGS := -7.0                      ## degrees: the other nail has gone
const ARROW := Vector3(0.05, 1.98, 0.06)         ## the arrow's middle
const ARROW_FACE := Rect2(-0.92, -0.3, 1.6, 0.6)         ## on it: where its word is
const POINTS := -4.0                     ## degrees: down the road
const SCRAPS := Vector3(-0.55, 1.34, 0.0)        ## the first scrap's middle
const SCRAP_FACE := Rect2(-0.46, -0.13, 0.94, 0.26)
const SCRAP_EVERY := 0.3                 ## metres down to the next
const STRAYS: Array[Vector2] = [Vector2(-0.12, 4.0), Vector2(0.14, -3.0), Vector2(-0.04, 2.0), Vector2(0.1, -5.0), Vector2(-0.1, 3.0)]   ## each scrap: metres aside, degrees
const SWINGS := 16.0                     ## degrees further, as it arrives
const WAITS := 0.7                       ## seconds: the place has just been uncovered
const SETTLES := 1.8                     ## seconds
const EACH := 0.09                       ## seconds between one scrap and the next
const NOTE := 0.2                        ## how high small writing is
const BRIGHT := 1.25                     ## highlighter that has to stay light beside sunlit sand
const FONT := 128                        ## pixels the letters are drawn at
const LIFT := 0.014                      ## metres between what lies on what
const SCRAP_PROUD := 0.026                ## a scrap's face, in front of its middle
const PROUD := 0.062                     ## a board's face, in front of its middle
const GRAIN := 100.0                     ## the paint box cuts in pixels: this many to a metre

var lit := -1:
	set(line):
		lit = line
		for i in _swipes.size():
			_swipes[i].visible = i == lit

var _hung: Array[Node3D] = []            ## the name, the arrow, the scraps: what swings as it arrives
var _on: Array[Node3D] = []              ## what each line is lettered on
var _spots: Array[Rect2] = []            ## and where on it: x to the right, y up, from its middle
var _swipes: Array[MeshInstance3D] = []


## title: on the name's board. big: the one thing to do, on the arrow; empty: the arrow says `note` and cannot be pressed.
## lines: the small choices, a scrap each. The lines are counted from the arrow, if it has one.
func show_words(title: String, big: String, lines: PackedStringArray, note := "") -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	_hung.clear()
	_on.clear()
	_spots.clear()
	_swipes.clear()
	var look := UiLook.STYLE
	add_child(POSTS.instantiate())
	var named := _hang(NAME, NAIL, HANGS)
	var name_paint := _letter(title, look.big_font, BOARD.size.y, look.paper_lit, BOARD.size.x)
	name_paint.shaded = true               # (white paint is as bright as the sun on it)
	name_paint.position = Vector3(BOARD.get_center().x, BOARD.get_center().y, PROUD)
	name_paint.rotation_degrees.z = -HANGS * 0.35      # (painted before it slipped, but never level)
	name_paint.outline_size = 22
	name_paint.outline_modulate = look.ink
	named.add_child(name_paint)
	var arrow := _hang(PLAY, ARROW, POINTS)
	if big.is_empty():
		var waits := _letter(note, look.font, NOTE, look.ink, INF)
		waits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		waits.width = ARROW_FACE.size.x / waits.pixel_size
		waits.position = Vector3(ARROW_FACE.get_center().x, ARROW_FACE.get_center().y, PROUD)
		arrow.add_child(waits)
	else:
		_line(arrow, ARROW_FACE, big, PROUD)
	for i in lines.size():
		var stray := STRAYS[i % STRAYS.size()]
		var scrap := _hang(SCRAP, SCRAPS + Vector3(stray.x, -SCRAP_EVERY * i, LIFT * (i % 2)), stray.y)
		_line(scrap, SCRAP_FACE, lines[i], SCRAP_PROUD)
	lit = lit


## Somebody has just put it up: each board swings on its nail, each scrap flutters as it is stuck on, one after the other.
func arrive() -> void:
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	for i in _hung.size():
		var rests := _hung[i].rotation_degrees.z
		_hung[i].rotation_degrees.z = rests + SWINGS * (-1.0 if i % 2 == 0 else 1.0)
		tween.tween_property(_hung[i], ^"rotation_degrees:z", rests, SETTLES).set_delay(WAITS + EACH * i)


## Where a line is on the screen: what lies over it can be pressed.
func rect_of(line: int, camera: Camera3D) -> Rect2:
	var spot := _spots[line]
	var seen := Rect2()
	for i in 4:
		var corner := spot.position + Vector2(spot.size.x * (i % 2), spot.size.y * floorf(i * 0.5))
		var at := camera.unproject_position(_on[line].global_transform * Vector3(corner.x, corner.y, 0.0))
		seen = Rect2(at, Vector2.ZERO) if i == 0 else seen.expand(at)
	return seen


func _hang(model: PackedScene, at: Vector3, turned: float) -> Node3D:
	var part := model.instantiate() as Node3D
	part.position = at
	part.rotation_degrees.z = turned
	add_child(part)
	_hung.append(part)
	return part


## One line that can be chosen: its word in marker, the highlighter under it.
func _line(on: Node3D, face: Rect2, words: String, proud: float) -> void:
	var look := UiLook.STYLE
	var swipe := slab(face.size * Vector2(1.04, 0.88), PaintBox.Kind.SWIPE, look.accent * BRIGHT, false, 20 + _spots.size())
	swipe.position = Vector3(face.get_center().x, face.get_center().y, proud)
	on.add_child(swipe)
	_swipes.append(swipe)
	var written := _letter(words, look.big_font, face.size.y, look.ink, face.size.x - 0.08)
	written.position = Vector3(face.position.x + 0.05 + _wide(written) * 0.5, face.get_center().y, proud + LIFT)
	on.add_child(written)
	_on.append(on)
	_spots.append(face)


## high: of its letters' line, metres. most: it is made smaller until it is no wider than this.
static func _letter(words: String, font: Font, high: float, colour: Color, most: float) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font = font
	label.font_size = FONT
	label.outline_size = 0
	label.modulate = colour
	label.shaded = false
	label.double_sided = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	label.pixel_size = high / FONT
	label.pixel_size = minf(label.pixel_size, most / maxf(_wide(label) / label.pixel_size, 1.0))
	return label


static func _wide(label: Label3D) -> float:
	return label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.font_size).x * label.pixel_size


## A flat piece cut as the paint box cuts, standing up, its middle at its origin.
static func slab(size: Vector2, kind: PaintBox.Kind, colour: Color, sunlit: bool, number: int) -> MeshInstance3D:
	var dice := RandomNumberGenerator.new()
	dice.seed = number
	var shape := PaintBox.tidy(PaintBox.outline(size * GRAIN, kind, UiLook.STYLE.wonk * 1.5, UiLook.STYLE.corner, dice))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for index: int in Geometry2D.triangulate_polygon(shape):
		tool.add_vertex(Vector3(shape[index].x / GRAIN - size.x * 0.5, size.y * 0.5 - shape[index].y / GRAIN, 0.0))
	var slab := MeshInstance3D.new()
	slab.mesh = tool.commit()
	slab.material_override = _paint(colour, sunlit)
	return slab


static func _paint(colour: Color, sunlit: bool) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(colour, 1.0)
	paint.roughness = 1.0
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if sunlit else BaseMaterial3D.SHADING_MODE_UNSHADED
	return paint
