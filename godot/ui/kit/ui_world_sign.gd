class_name UiWorldSign
extends Node3D
## A sign somebody made, standing in the world: the game's name painted across three planks that hang crooked between
## two posts, and under it a piece of cardboard with the choices lettered down it in marker. The highlighter lies over the
## line that `lit` says. A screen lays its unseen buttons over the lines (rect_of): the words are in the picture, not on it.
## It faces its own +Z and stands on its origin.

const PLANK := Vector2(3.3, 0.37)        ## each of the three, metres
const TOP := 3.3                         ## of the planks, over the ground
const HANGS := -3.5                      ## degrees: one nail has gone
const SWINGS := 13.0                     ## degrees further, as it arrives
const DROPS := 0.35                      ## metres the cardboard slips down then
const WAITS := 0.7                       ## seconds: the place has just been uncovered
const SETTLES := 1.8                     ## seconds
const CARD_LEANS := 2.5                  ## degrees
const POSTS := 1.38                      ## to each side
const CARD_WIDE := 1.75
const CARD_UNDER := 0.16                 ## the gap between planks and cardboard
const CARD_ASIDE := -0.5
const BIG := 0.46                        ## how high a line is: the first
const LINE := 0.27                       ## the others
const NOTE := 0.2                        ## what is written small above them
const MARGIN := 0.12
const SUNLIT := 0.8                       ## of its colours: the sun adds the rest
const BRIGHT := 1.25                     ## paint that has to stay light beside sunlit sand
const FONT := 128                        ## pixels the letters are drawn at
const LIFT := 0.012                      ## metres between what lies on what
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


## title: on the planks. lines: on the cardboard, the first one big. note: small above them; empty: nothing.
func show_words(title: String, lines: PackedStringArray, note := "") -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	_spots.clear()
	_swipes.clear()
	var look := UiLook.STYLE
	for side: float in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.13, TOP + 0.5 + side * 0.12, 0.13)
		post.mesh = box
		post.material_override = _paint(look.wood.darkened(0.25), true)
		post.position = Vector3(POSTS * side, box.size.y * 0.5 - 0.3, -0.08)
		post.rotation_degrees = Vector3(2.0 * side, 0.0, -2.5 * side - 1.0)
		add_child(post)
	var nail := Vector3(-PLANK.x * 0.5 + 0.25, TOP - PLANK.y * 0.5, 0.0)       # the one that still holds
	_planks = Node3D.new()
	_planks.position = nail
	_planks.rotation_degrees.z = HANGS
	add_child(_planks)
	var board := Node3D.new()
	board.position = Vector3(0.0, TOP - PLANK.y * 1.5, 0.0) - nail
	_planks.add_child(board)
	for i in 3:
		var plank := _slab(Vector2(PLANK.x - 0.1 * (i % 2), PLANK.y), PaintBox.Kind.SCRAP, look.sign_paint.darkened(0.07 * ((i + 1) % 3)) * SUNLIT, true, i + 11)
		plank.position = Vector3(0.05 * (i - 1), (1 - i) * (PLANK.y + 0.012), 0.0)
		plank.rotation_degrees.z = 0.7 * (i - 1)
		board.add_child(plank)
	var named := _letter(title, look.big_font, PLANK.y * 3.2, look.paper_lit, PLANK.x - 0.35)
	named.shaded = true                    # (white paint is as bright as the sun on it)
	named.position.z = LIFT * 2.0
	named.outline_size = 22
	named.outline_modulate = look.ink
	board.add_child(named)
	_cardboard(lines, note)
	lit = lit


## Somebody has just hung it up: the planks swing on their nail and the cardboard settles.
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
	var high := MARGIN * 2.0 + (NOTE + MARGIN * 0.5 if not note.is_empty() else 0.0) + BIG + LINE * maxi(lines.size() - 1, 0)
	_card = Node3D.new()
	_card.position = Vector3(CARD_ASIDE, TOP - PLANK.y * 3.0 - CARD_UNDER - high * 0.5, 0.05)
	_card.rotation_degrees.z = CARD_LEANS
	add_child(_card)
	_card.add_child(_slab(Vector2(CARD_WIDE, high), PaintBox.Kind.SHEET, look.card * SUNLIT, true, 5))
	for side: float in [-1.0, 1.0]:
		var strip := _slab(Vector2(0.36, 0.11), PaintBox.Kind.TAPE, look.tape, true, 7 + int(side))
		strip.position = Vector3(CARD_WIDE * 0.5 * side - 0.04 * side, high * 0.5 - 0.03, LIFT)
		strip.rotation_degrees.z = -38.0 * side
		_card.add_child(strip)
	var left := -CARD_WIDE * 0.5 + MARGIN
	var y := high * 0.5 - MARGIN
	if not note.is_empty():
		var small := _letter(note, look.font, NOTE, look.ink, CARD_WIDE - MARGIN * 2.0)
		small.position = Vector3(left + _wide(small) * 0.5, y - NOTE * 0.5, LIFT * 2.0)
		_card.add_child(small)
		y -= NOTE + MARGIN * 0.5
	for i in lines.size():
		var tall := BIG if i == 0 else LINE
		var spot := Rect2(left, y - tall, CARD_WIDE - MARGIN * 2.0, tall)
		var swipe := _slab(spot.size * Vector2(1.04, 0.86), PaintBox.Kind.SWIPE, look.accent * BRIGHT, false, 20 + i)
		swipe.position = Vector3(0.0, spot.get_center().y, LIFT)
		_card.add_child(swipe)
		_swipes.append(swipe)
		var words := _letter(lines[i], look.big_font, tall, look.ink, spot.size.x - 0.1)
		words.position = Vector3(left + 0.07 + _wide(words) * 0.5, spot.get_center().y, LIFT * 2.0)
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
static func _slab(size: Vector2, kind: PaintBox.Kind, colour: Color, sunlit: bool, number: int) -> MeshInstance3D:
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
