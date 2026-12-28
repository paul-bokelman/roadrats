class_name UiThemeMaker
extends RefCounted
## Makes the two Themes the interface wears, from the style and the measures in ui_look.gd, and saves them beside this file:
## ui_theme (screens: ink on paper) and hud_theme (words that stand on the game itself: marker with a dark edge).
## Both have the same names for a node to use.

const FOLDER := "res://ui/theme/"
const TINY := 4.0                       ## a scroll bar's half
const TRACK := 5.0                      ## half of a slider's
const KNOB := 28                        ## pixels: a slider's knob
const KNOB_PEN := 2.8
const PHOTO_EDGE := 12.0                ## the white round a photo
const PHOTO_FOOT := 4.0                 ## under it, where the words go

static var _theme: Theme
static var _look: UiStyle


static func all() -> Dictionary[String, Theme]:
	return {"ui_theme": make(false), "hud_theme": make(true)}


static func save() -> Error:
	var made := all()
	for title: String in made:
		var error := ResourceSaver.save(made[title], FOLDER + title + ".tres")
		if error != OK:
			return error
	return OK


## in_play: for words with nothing behind them but the game.
static func make(in_play: bool) -> Theme:
	_look = UiLook.STYLE
	_theme = Theme.new()
	_theme.default_font = _look.font
	_theme.default_font_size = _look.body_size
	_lettering(in_play)
	_panels()
	_button()
	_tab()
	_unseen()
	_field()
	_slider()
	_scroll_bar()
	_spacing()
	if in_play:
		_stand_alone()
	var made := _theme
	_theme = null
	return made


static func _lettering(in_play: bool) -> void:
	var words := _look.text if in_play else _look.ink
	var small := _look.quiet if in_play else _look.pencil
	_theme.set_color(&"font_color", &"Label", words)
	_label(&"TitleText", _look.title_size, words, _look.big_font)
	_label(&"LogoText", UiLook.LOGO, _look.text, _look.big_font)
	_label(&"HeadingText", _look.button_size, words, _look.big_font)
	_label(&"CountText", UiLook.COUNT, _look.accent if in_play else _look.grease, _look.big_font)
	_label(&"QuietText", _look.body_size, small)
	_label(&"SmallText", _look.small_size, small)
	_label(&"KeyText", _look.small_size, _look.ink)
	_label(&"GoodText", _look.body_size, _look.good if in_play else _look.good_ink)
	_label(&"WarningText", _look.body_size, _look.warning if in_play else _look.warning_ink)
	_label(&"BadText", _look.body_size, _look.bad if in_play else _look.bad_ink)
	_label(&"TapeText", _look.body_size, _look.ink)                         # on a strip of tape, wherever it is stuck
	_label(&"StampText", UiLook.BIG_BUTTON + 12, Color(_look.grease, 0.6), _look.big_font)   # banged on with a rubber stamp
	_label(&"CashText", _look.button_size + 14, _look.good, _look.big_font)      # the wad, when it changes
	_label(&"NameText", _look.button_size, _look.text, _look.big_font)     # what he looks at: on the world, always
	_label(&"SkyText", UiLook.COUNT, _look.text, _look.big_font)           # the one big moment, across the sky
	for kind: StringName in [&"CashText", &"NameText", &"LogoText", &"SkyText"]:
		_edge(kind, _look.text_edge)
	_theme.set_constant(&"outline_size", &"SkyText", _look.text_edge * 2)
	for kind: StringName in [&"TitleText", &"HeadingText", &"StampText", &"CashText", &"NameText", &"SkyText"]:
		_theme.set_constant(&"line_spacing", kind, -6)


## No paper in play: the words have a dark edge instead.
static func _stand_alone() -> void:
	for kind: StringName in [&"Label", &"TitleText", &"HeadingText", &"CountText", &"QuietText", &"SmallText", &"GoodText", &"WarningText", &"BadText"]:
		_edge(kind, _look.text_edge)
	for kind: StringName in [&"TapeText", &"KeyText"]:                     # (ink on tape and on a scrap: no dark under it)
		_theme.set_constant(&"outline_size", kind, 0)
		_theme.set_constant(&"shadow_outline_size", kind, 0)
		_theme.set_color(&"font_shadow_color", kind, Color(_look.under, 0.0))
	for size: StringName in [&"outline_size", &"shadow_outline_size"]:      # (small words keep their insides)
		_theme.set_constant(size, &"SmallText", _look.text_edge - 2)


static func _edge(kind: StringName, wide: int) -> void:
	_theme.set_constant(&"outline_size", kind, wide if kind != &"LogoText" else UiLook.LOGO_EDGE)
	_theme.set_color(&"font_outline_color", kind, _look.under)
	if kind == &"LogoText":
		_theme.set_color(&"font_shadow_color", kind, _look.grease)
		_theme.set_constant(&"shadow_outline_size", kind, UiLook.LOGO_EDGE)
		for way: StringName in [&"shadow_offset_x", &"shadow_offset_y"]:
			_theme.set_constant(way, kind, UiLook.LOGO_DROP)
		_theme.set_constant(&"line_spacing", kind, -UiLook.LOGO / 3)
		return
	_theme.set_color(&"font_shadow_color", kind, _look.under)             # (the pen pressed harder underneath: weight on bright sand)
	_theme.set_constant(&"shadow_outline_size", kind, wide)
	_theme.set_constant(&"shadow_offset_x", kind, 0)
	_theme.set_constant(&"shadow_offset_y", kind, UiLook.PRESSED)


static func _panels() -> void:
	var shadow := Color(_look.under, 0.45)
	_panel(&"Shade", &"Panel", _flat(_look.shade))
	_panel(&"Cover", &"Panel", _flat(_look.paper))
	var sheet := _box(PaintBox.Kind.SHEET, _look.paper, UiLook.EDGE, UiLook.EDGE)       # the back of a road map, taped up
	sheet.under = shadow
	sheet.tape = _look.tape
	_panel(&"ScreenPanel", &"PanelContainer", sheet)
	var note := _box(PaintBox.Kind.SHEET, _look.paper, UiLook.WIDE, UiLook.GAP)        # a corner torn off it
	note.under = shadow
	_panel(&"Note", &"PanelContainer", note)
	var card := _box(PaintBox.Kind.SHEET, _look.card, UiLook.WIDE, UiLook.WIDE)       # torn off a box: a sign
	card.under = shadow
	card.creases = 0.0
	card.wonk = _look.wonk * 2.0
	_panel(&"Card", &"PanelContainer", card)
	var strip := _box(PaintBox.Kind.TAPE, _look.tape, UiLook.WIDE * 1.5, UiLook.TIGHT)
	strip.under = Color(_look.under, 0.3)
	strip.thick = 3.0
	_panel(&"Tape", &"PanelContainer", strip)
	var till := _box(PaintBox.Kind.RECEIPT, _look.paper_lit, UiLook.WIDE * 1.5, UiLook.WIDE * 1.5)
	till.under = shadow
	_panel(&"Receipt", &"PanelContainer", till)
	var photo := _box(PaintBox.Kind.SCRAP, _look.paper_lit, PHOTO_EDGE, PHOTO_EDGE)
	photo.content_margin_bottom = PHOTO_FOOT
	photo.under = shadow
	photo.wonk = 1.5
	_panel(&"Photo", &"PanelContainer", photo)
	_panel(&"Flash", &"Panel", _flat(_look.paper_lit))
	_panel(&"HudPanel", &"PanelContainer", _nothing(0))
	var ruled := _box(PaintBox.Kind.RULE, Color(_look.pencil, 0.55))
	_panel(&"Row", &"PanelContainer", ruled)
	var lit := _box(PaintBox.Kind.SWIPE, _look.accent)
	lit.mark = _look.grease
	_panel(&"RowLit", &"PanelContainer", lit)
	for row: StringName in [&"Row", &"RowLit"]:
		_theme.get_stylebox(&"panel", row).content_margin_left = _look.padding * 4.5
	var cap := _box(PaintBox.Kind.SCRAP, _look.paper_lit, 8, 1)
	cap.edge = _look.ink
	cap.under = _look.ink
	cap.thick = 2.5
	cap.wonk = 2.0
	_panel(&"KeyCap", &"PanelContainer", cap)
	_panel(&"KeyMouse", &"PanelContainer", _nothing(0))
	_theme.set_stylebox(&"separator", &"HSeparator", _box(PaintBox.Kind.RULE, _look.ink, 0, UiLook.TIGHT))
	var dot := _box(PaintBox.Kind.SCRAP, _look.grease, UiLook.DOT * 0.5, UiLook.DOT * 0.5)
	dot.corner = UiLook.DOT * 0.5
	dot.edge = _look.under
	_panel(&"Dot", &"PanelContainer", dot)


## A choice is a word in marker. The one you are on has the highlighter over it and an arrow beside it.
static func _button() -> void:
	_theme.set_font(&"font", &"Button", _look.big_font)
	_theme.set_font_size(&"font_size", &"Button", _look.button_size)
	var here := _box(PaintBox.Kind.SWIPE, _look.accent)
	here.mark = _look.grease
	var rest := _nothing(0)
	for box: StyleBox in [here, rest]:
		box.content_margin_left = _look.padding * 4.5
		box.content_margin_right = _look.padding * 2.0
	_theme.set_stylebox(&"normal", &"Button", rest)
	_theme.set_stylebox(&"disabled", &"Button", rest)
	_theme.set_color(&"font_color", &"Button", _look.ink)
	_theme.set_color(&"font_disabled_color", &"Button", _look.pencil)
	for state: StringName in [&"hover", &"pressed", &"focus", &"hover_pressed"]:
		_theme.set_stylebox(state, &"Button", here)
	for state: StringName in [&"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		_theme.set_color(state, &"Button", _look.ink)
	_theme.set_constant(&"outline_size", &"Button", 0)
	_theme.set_type_variation(&"BigButton", &"Button")          # the one big thing on a screen
	_theme.set_font_size(&"font_size", &"BigButton", UiLook.BIG_BUTTON)


## The page you are on is a paper tab with a pen line round it; the others only words.
static func _tab() -> void:
	_theme.set_type_variation(&"Tab", &"Button")
	_theme.set_font_size(&"font_size", &"Tab", _look.button_size - 6)
	var off := _box(PaintBox.Kind.TAPE, _look.tape.darkened(0.1), _look.padding * 2.5, _look.padding * 0.6)      # a strip of tape with a word on it
	var on := _box(PaintBox.Kind.TAPE, _look.accent, _look.padding * 2.5, _look.padding * 0.6)                   # the open one: the yellow flag
	on.under = Color(_look.under, 0.45)
	for state: StringName in [&"normal", &"hover", &"disabled"]:
		_theme.set_stylebox(state, &"Tab", off)
	_theme.set_color(&"font_color", &"Tab", _look.pencil)
	for state: StringName in [&"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		_theme.set_color(state, &"Tab", _look.ink)
	_theme.set_color(&"font_hover_color", &"Tab", _look.ink)
	for state: StringName in [&"pressed", &"hover_pressed", &"focus"]:
		_theme.set_stylebox(state, &"Tab", on)


## Buttons that lie over something painted in the world.
static func _unseen() -> void:
	_theme.set_type_variation(&"Unseen", &"Button")
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		_theme.set_stylebox(state, &"Unseen", _nothing(0))
	for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		_theme.set_color(state, &"Unseen", Color.TRANSPARENT)
	_theme.set_font_size(&"font_size", &"Unseen", 1)       # (its word is in the picture: the button is only where to press)


## A line to write on.
static func _field() -> void:
	var typing := _box(PaintBox.Kind.SWIPE, _look.accent)
	typing.mark = _look.grease
	_theme.set_stylebox(&"normal", &"LineEdit", _box(PaintBox.Kind.RULE, _look.ink))
	_theme.set_stylebox(&"focus", &"LineEdit", typing)
	for box: StringName in [&"normal", &"focus"]:
		_theme.get_stylebox(box, &"LineEdit").content_margin_left = _look.padding * 4.5
	_theme.set_color(&"font_color", &"LineEdit", _look.ink)
	_theme.set_color(&"font_placeholder_color", &"LineEdit", _look.pencil)
	_theme.set_color(&"caret_color", &"LineEdit", _look.grease)
	_theme.set_color(&"selection_color", &"LineEdit", Color(_look.grease, 0.3))


## A pencil line, gone over in grease pencil as far as it is set.
static func _slider() -> void:
	var track := _box(PaintBox.Kind.SWIPE, Color(_look.ink, 0.22), 0, TRACK * 0.6)
	var filled := _box(PaintBox.Kind.SWIPE, _look.grease, 0, TRACK)
	_theme.set_stylebox(&"slider", &"HSlider", track)
	_theme.set_stylebox(&"grabber_area", &"HSlider", filled)
	_theme.set_stylebox(&"grabber_area_highlight", &"HSlider", filled)
	var knob := _knob()
	for icon: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		_theme.set_icon(icon, &"HSlider", knob)


## A knob as a hand draws one: not quite round, a pen line about it.
static func _knob() -> ImageTexture:
	var picture := Image.create(KNOB, KNOB, false, Image.FORMAT_RGBA8)
	var middle := Vector2.ONE * (KNOB - 1) * 0.5
	for y in KNOB:
		for x in KNOB:
			var from := Vector2(x, y) - middle
			var round_ := (KNOB * 0.5 - 2.0) * (1.0 + 0.07 * sin(from.angle() * 3.0 + 1.0))
			var pen := clampf(from.length() - (round_ - KNOB_PEN) + 0.5, 0.0, 1.0)
			picture.set_pixel(x, y, Color(_look.paper_lit.lerp(_look.ink, pen), clampf(round_ - from.length() + 0.5, 0.0, 1.0)))
	return ImageTexture.create_from_image(picture)


static func _scroll_bar() -> void:
	_theme.set_constant(&"scrollbar_h_separation", &"ScrollContainer", UiLook.GAP)
	_theme.set_stylebox(&"scroll", &"VScrollBar", _box(PaintBox.Kind.SCRAP, Color(_look.ink, 0.12), TINY, TINY))
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		_theme.set_stylebox(state, &"VScrollBar", _box(PaintBox.Kind.SCRAP, _look.pencil, TINY, TINY))


static func _spacing() -> void:
	for box: StringName in [&"VBoxContainer", &"HBoxContainer"]:
		_theme.set_constant(&"separation", box, UiLook.GAP)
	_space(&"TightColumn", &"VBoxContainer", UiLook.TIGHT)
	_space(&"WideColumn", &"VBoxContainer", UiLook.WIDE)
	_space(&"WideLine", &"HBoxContainer", UiLook.WIDE)
	_theme.set_type_variation(&"ScreenEdge", &"MarginContainer")
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		_theme.set_constant(side, &"ScreenEdge", UiLook.EDGE)


# --- Helpers ---

static func _label(name: StringName, size: int, colour: Color, font: Font = null) -> void:
	_theme.set_type_variation(name, &"Label")
	_theme.set_font_size(&"font_size", name, size)
	_theme.set_color(&"font_color", name, colour)
	if font != null:
		_theme.set_font(&"font", name, font)


static func _panel(name: StringName, base: StringName, box: StyleBox) -> void:
	_theme.set_type_variation(name, base)
	_theme.set_stylebox(&"panel", name, box)


static func _space(name: StringName, base: StringName, gap: int) -> void:
	_theme.set_type_variation(name, base)
	_theme.set_constant(&"separation", name, gap)


## sides, ends: how far it reaches past what is in it; left out: as the style says.
static func _box(kind: PaintBox.Kind, colour: Color, sides := -1.0, ends := -1.0) -> PaintBox:
	var box := PaintBox.make(_look, kind, colour, _look.padding * 2.0 if sides < 0.0 else sides, float(_look.padding) if ends < 0.0 else ends)
	if kind != PaintBox.Kind.SHEET:
		box.wonk = minf(_look.wonk, 2.5)
	return box


static func _flat(colour: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	return box


static func _nothing(margin: float) -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.set_content_margin_all(margin)
	return box
