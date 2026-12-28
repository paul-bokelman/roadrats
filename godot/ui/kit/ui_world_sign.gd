class_name UiWorldSign
extends Node3D
## A sign somebody made, standing in the world (the kit's start_sign models): the game's name painted across a board of
## three planks that hangs by its last nail between two leaning posts, and under it the side of a cardboard box, taped to
## old boards, with the choices lettered down it in marker. The highlighter lies over the
## line that `lit` says. A screen lays its unseen buttons over the lines (rect_of): the words are in the picture, not on it.
## It faces its own +Z and stands on its origin.

const POSTS := preload("res://kit/models/stops/start_sign_posts.glb")      ## what stands (tools/kit/menu_sign.py)
const NAME := preload("res://kit/models/stops/start_sign_name.glb")        ## the board: its origin is its one nail
const CARD := preload("res://kit/models/stops/start_sign_card.glb")        ## the cardboard: its origin is its top edge

const NAIL := Vector3(-1.32, 3.5, 0.05)   ## where the board hangs
const BOARD := Rect2(0.12, -0.96, 2.62, 1.1)     ## on the board, from its nail: where the name is painted
const HANGS := -7.0                      ## degrees: the other nail has gone
const SWINGS := 16.0                     ## degrees further, as it arrives
const DROPS := 0.35                      ## metres the cardboard slips down then
const WAITS := 0.7                       ## seconds: the place has just been uncovered
const SETTLES := 1.8                     ## seconds
const TAPED := Vector3(-0.55, 2.32, 0.03)        ## the middle of the cardboard's top edge
const CARD_LEANS := 3.0                  ## degrees
const CARD_WIDE := 1.75                  ## what of it is written on
const BIG := 0.46                        ## how high a line is: the first
const LINE := 0.26                       ## the others
const NOTE := 0.2                        ## what is written small above them
const MARGIN := 0.13
const BRIGHT := 1.25                     ## highlighter that has to stay light beside sunlit sand
const FONT := 128                        ## pixels the letters are drawn at
const LIFT := 0.014                      ## metres between what lies on what
const PROUD := 0.062                     ## the board's face, in front of its nail
const GRAIN := 100.0                     ## the paint box cuts in pixels: this many to a metre

var lit := -1:
	set(line):
		lit = line
		for i in _swipes.size():
			_swipes[i].visible = i == lit

var _planks: Node3D                      ## they turn about their nail
var _card: Node3D
var _spots: Array[Rect2] = []            ## of the lines, on the cardboard: x to the right, y up, from its middle
var _swipes: Array[MeshInstance3D] = []


## title: on the board. lines: on the cardboard, the first one big. note: small above them; empty: nothing.
func show_words(title: String, lines: PackedStringArray, note := "") -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	_spots.clear()
	_swipes.clear()
	var look := UiLook.STYLE
	add_child(POSTS.instantiate())
	_planks = NAME.instantiate() as Node3D
	_planks.position = NAIL
	_planks.rotation_degrees.z = HANGS
	add_child(_planks)
	var named := _letter(title, look.big_font, BOARD.size.y, look.paper_lit, BOARD.size.x)
	named.shaded = true                    # (white paint is as bright as the sun on it)
	named.position = Vector3(BOARD.get_center().x, BOARD.get_center().y, PROUD)
	named.rotation_degrees.z = -HANGS * 0.35       # (painted before it slipped, but never level)
	named.outline_size = 22
	named.outline_modulate = look.ink
	_planks.add_child(named)
	_cardboard(lines, note)
	lit = lit


## Somebody has just hung it up: the board swings on its nail and the cardboard settles.
func arrive() -> void:
	var rest := _card.position
	_planks.rotation_degrees.z = HANGS - SWINGS
	_card.rotation_degrees.z = CARD_LEANS + SWINGS
	_card.position = rest + Vector3.UP * DROPS
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	tween.tween_property(_planks, ^"rotation_degrees:z", HANGS, SETTLES).set_trans(Tween.TRANS_ELASTIC).set_delay(WAITS)
	tween.tween_property(_card, ^"rotation_degrees:z", CARD_LEANS, SETTLES * 0.8).set_trans(Tween.TRANS_ELASTIC).set_delay(WAITS + 0.15)
	tween.tween_property(_card, ^"position", rest, SETTLES * 0.4).set_trans(Tween.TRANS_BOUNCE).set_delay(WAITS + 0.15)


## Where a line is on the screen: what lies over it can be pressed.
func rect_of(line: int, camera: Camera3D) -> Rect2:
	var spot := _spots[line]
	var seen := Rect2()
	for i in 4:
		var corner := spot.position + Vector2(spot.size.x * (i % 2), spot.size.y * floorf(i * 0.5))
		var at := camera.unproject_position(_card.global_transform * Vector3(corner.x, corner.y, 0.0))
		seen = Rect2(at, Vector2.ZERO) if i == 0 else seen.expand(at)
	return seen


func _cardboard(lines: PackedStringArray, note: String) -> void:
	var look := UiLook.STYLE
	_card = CARD.instantiate() as Node3D
	_card.position = TAPED
	_card.rotation_degrees.z = CARD_LEANS
	add_child(_card)
	var left := -CARD_WIDE * 0.5
	var y := -MARGIN * 1.6
	if not note.is_empty():
		var small := _letter(note, look.font, NOTE, look.ink, CARD_WIDE)
		small.position = Vector3(left + _wide(small) * 0.5, y - NOTE * 0.5, LIFT * 2.0)
		_card.add_child(small)
		y -= NOTE + MARGIN * 0.5
	for i in lines.size():
		var tall := BIG if i == 0 else LINE
		var spot := Rect2(left, y - tall, CARD_WIDE, tall)
		var swipe := slab(spot.size * Vector2(1.03, 0.86), PaintBox.Kind.SWIPE, look.accent * BRIGHT, false, 20 + i)
		swipe.position = Vector3(0.0, spot.get_center().y, LIFT)
		_card.add_child(swipe)
		_swipes.append(swipe)
		var words := _letter(lines[i], look.big_font, tall, look.ink, spot.size.x - 0.1)
		words.position = Vector3(left + 0.07 + _wide(words) * 0.5, spot.get_center().y, LIFT * 2.0)
		words.rotation_degrees.z = (i % 3 - 1) * 1.2
		_card.add_child(words)
		_spots.append(spot)
		y -= tall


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
