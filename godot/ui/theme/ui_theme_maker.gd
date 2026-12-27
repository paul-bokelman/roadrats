class_name UiThemeMaker
extends RefCounted
## Makes the four Themes the interface wears, from the style and the measures in ui_look.gd, and saves them beside this file:
## ui_theme (screens), hud_theme (words that stand on the game itself), chalk_theme and paper_theme (boards in the world).
## All have the same names for a node to use.

const FOLDER := "res://ui/theme/"
const TINY := 4.0                       ## a scroll bar's half
const TRACK := 7.0                      ## half of a slider's

static var _theme: Theme
static var _look: UiStyle


static func all() -> Dictionary[String, Theme]:
	return {
		"ui_theme": make(false),
		"hud_theme": make(true),
		"chalk_theme": make_board(UiLook.CHALK),
		"paper_theme": make_board(UiLook.PAPER),
	}


## Whatever wears them now shows it at once (the lab, while a value is moved).
static func refresh() -> void:
	var made := all()
	for title: String in made:
		var worn := load(FOLDER + title + ".tres") as Theme
		worn.clear()
		worn.merge_with(made[title])


static func save() -> Error:
	var made := all()
	for title: String in made:
		var error := ResourceSaver.save(made[title], FOLDER + title + ".tres")
		if error != OK:
			return error
	return OK


## in_play: for words with nothing behind them but the game.
static func make(in_play: bool) -> Theme:
	_begin(UiLook.STYLE.font, UiLook.STYLE.body_size)
	_lettering()
	_panels()
	_button()
	_big_button()
	_tab()
	_unseen()
	_field()
	_slider()
	_scroll_bar()
	_spacing()
	if in_play:
		_stand_alone()
	return _done()


## colours: UiLook.CHALK or UiLook.PAPER.
static func make_board(colours: Dictionary[StringName, Color]) -> Theme:
	_begin(UiLook.STYLE.font, UiLook.BODY)
	_theme.set_color(&"font_color", &"Label", colours.text)
	_label(&"TitleText", UiLook.TITLE, colours.text, _look.big_font)
	_label(&"HeadingText", UiLook.HEADING, colours.text, _look.big_font)
	_label(&"QuietText", UiLook.BODY, colours.quiet)
	_label(&"SmallText", UiLook.SMALL, colours.quiet)
	_label(&"KeyText", UiLook.SMALL, colours.text)
	_label(&"GoodText", UiLook.BODY, colours.good)
	_label(&"WarningText", UiLook.BODY, colours.warning)
	_label(&"BadText", UiLook.BODY, colours.bad)
	_panel(&"Board", &"PanelContainer", _flat(colours.board, UiLook.GAP))
	var ruled := _flat(colours.board, UiLook.TIGHT)          # a line drawn under it
	ruled.draw_center = false
	ruled.border_width_bottom = UiLook.OUTLINE
	ruled.border_color = colours.rule
	_panel(&"Row", &"PanelContainer", ruled)
	var lit := _paint(colours.lit, UiLook.GAP * 2.0, UiLook.TIGHT)
	lit.mark = colours.accent
	lit.content_margin_left = UiLook.WIDE * 1.5
	_panel(&"RowLit", &"PanelContainer", lit)
	_panel(&"KeyCap", &"PanelContainer", _cut(colours.lit, UiLook.GAP, UiLook.TIGHT))
	_panel(&"KeyMouse", &"PanelContainer", _nothing(0))
	var photo := _flat(UiLook.PAPER.lit, UiLook.TIGHT)       # the white edge of one
	photo.set_corner_radius_all(UiLook.OUTLINE)
	photo.set_content_margin_all(UiLook.TIGHT)
	_panel(&"Pinned", &"PanelContainer", photo)
	_spacing()
	return _done()


static func _lettering() -> void:
	_theme.set_color(&"font_color", &"Label", _look.text)
	_label(&"TitleText", _look.title_size, _look.text, _look.big_font)
	_label(&"LogoText", UiLook.LOGO, _look.text, _look.big_font)
	_label(&"HeadingText", _look.button_size, _look.text, _look.big_font)
	_label(&"CountText", UiLook.COUNT, _look.accent, _look.big_font)
	_label(&"QuietText", _look.body_size, _look.quiet)
	_label(&"SmallText", _look.small_size, _look.quiet)
	_label(&"KeyText", _look.small_size, _look.accent_text)
	_label(&"GoodText", _look.body_size, _look.good)
	_label(&"WarningText", _look.body_size, _look.warning)
	_label(&"BadText", _look.body_size, _look.bad)


## No boxes in play: the words have a dark edge instead.
static func _stand_alone() -> void:
	_panel(&"HudPanel", &"PanelContainer", _nothing(0))
	for kind: StringName in [&"Label", &"TitleText", &"HeadingText", &"CountText", &"QuietText", &"SmallText", &"GoodText", &"WarningText", &"BadText"]:
		_theme.set_constant(&"outline_size", kind, _look.text_edge)
		_theme.set_color(&"font_outline_color", kind, Color(_look.under, 0.85))
	_theme.set_constant(&"outline_size", &"KeyText", 0)
	_theme.set_constant(&"outline_size", &"LogoText", UiLook.LOGO_EDGE)
	_theme.set_color(&"font_outline_color", &"LogoText", _look.under)
	_theme.set_color(&"font_shadow_color", &"LogoText", _look.accent)
	_theme.set_constant(&"shadow_outline_size", &"LogoText", UiLook.LOGO_EDGE)
	for way: StringName in [&"shadow_offset_x", &"shadow_offset_y"]:
		_theme.set_constant(way, &"LogoText", UiLook.LOGO_DROP)
	_theme.set_constant(&"line_spacing", &"LogoText", -UiLook.LOGO / 4)
	for kind: StringName in [&"QuietText", &"SmallText"]:
		_theme.set_color(&"font_color", kind, _look.quiet.lerp(_look.text, 0.4))     # (it has more to stand out from)


static func _panels() -> void:
	_panel(&"Shade", &"Panel", _flat(_look.shade, 0))
	_panel(&"Cover", &"Panel", _flat(Color(_look.shade, 1.0), 0))
	_panel(&"ScreenPanel", &"PanelContainer", _nothing(UiLook.EDGE))    # the game itself, dimmed, is the panel
	_panel(&"HudPanel", &"PanelContainer", _paint(_look.field))
	_panel(&"Row", &"PanelContainer", _paint(_look.field))
	var lit := _paint(_look.field_lit)
	lit.mark = _look.accent
	_panel(&"RowLit", &"PanelContainer", lit)
	for row: StringName in [&"Row", &"RowLit"]:
		_theme.get_stylebox(&"panel", row).content_margin_left = _look.padding * 3.0
	var cap := _cut(_look.text, 9, 2)
	cap.under = _look.under
	cap.thick = 2.5
	_panel(&"KeyCap", &"PanelContainer", cap)
	_panel(&"KeyMouse", &"PanelContainer", _nothing(0))
	_panel(&"Dot", &"PanelContainer", _cut(_look.accent, UiLook.DOT * 0.5, UiLook.DOT * 0.5))


static func _button() -> void:
	_theme.set_font(&"font", &"Button", _look.big_font)
	_theme.set_font_size(&"font_size", &"Button", _look.button_size)
	var here := _paint(_look.accent)
	var rest := _paint(_look.field)
	for box: PaintBox in [here, rest]:
		box.under = _look.under
		box.thick = _look.thick
	_theme.set_stylebox(&"normal", &"Button", rest)
	_theme.set_stylebox(&"disabled", &"Button", _paint(Color(_look.field, 0.5)))
	_theme.set_color(&"font_color", &"Button", _look.text)
	_theme.set_color(&"font_disabled_color", &"Button", _look.quiet)
	for state: StringName in [&"hover", &"pressed", &"focus"]:
		_theme.set_stylebox(state, &"Button", here)
	for state: StringName in [&"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		_theme.set_color(state, &"Button", _look.accent_text)


## The one big thing on a screen.
static func _big_button() -> void:
	_theme.set_type_variation(&"BigButton", &"Button")
	_theme.set_font_size(&"font_size", &"BigButton", UiLook.BIG_BUTTON)


## The page you are on is cream; the others only words. Yellow stays for the control you are on.
static func _tab() -> void:
	_theme.set_type_variation(&"Tab", &"Button")
	_theme.set_font_size(&"font_size", &"Tab", _look.body_size)
	_theme.set_stylebox(&"normal", &"Tab", _paint(Color(_look.field, 0.55)))
	_theme.set_stylebox(&"hover", &"Tab", _paint(_look.field_lit))
	_theme.set_color(&"font_hover_color", &"Tab", _look.text)
	for state: StringName in [&"pressed", &"hover_pressed"]:
		_theme.set_stylebox(state, &"Tab", _paint(_look.text))
	for state: StringName in [&"font_pressed_color", &"font_hover_pressed_color"]:
		_theme.set_color(state, &"Tab", _look.accent_text)


## Buttons that lie over something painted in the world (HangingMenu).
static func _unseen() -> void:
	_theme.set_type_variation(&"Unseen", &"Button")
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		_theme.set_stylebox(state, &"Unseen", _nothing(0))
	for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		_theme.set_color(state, &"Unseen", Color.TRANSPARENT)


static func _field() -> void:
	var typing := _paint(_look.field_lit)
	typing.mark = _look.accent
	_theme.set_stylebox(&"normal", &"LineEdit", _paint(_look.field))
	_theme.set_stylebox(&"focus", &"LineEdit", typing)
	for box: StringName in [&"normal", &"focus"]:
		_theme.get_stylebox(box, &"LineEdit").content_margin_left = _look.padding * 3.0
	_theme.set_color(&"font_color", &"LineEdit", _look.text)
	_theme.set_color(&"font_placeholder_color", &"LineEdit", _look.quiet)
	_theme.set_color(&"caret_color", &"LineEdit", _look.accent)


static func _slider() -> void:
	var track := _paint(_look.under, 0, TRACK)
	var filled := _paint(_look.accent, 0, TRACK)
	for box: PaintBox in [track, filled]:
		box.rough = minf(_look.rough, TRACK)
		box.wonk = minf(_look.wonk, 1.5)
	_theme.set_stylebox(&"slider", &"HSlider", track)
	_theme.set_stylebox(&"grabber_area", &"HSlider", filled)
	_theme.set_stylebox(&"grabber_area_highlight", &"HSlider", filled)
	for icon: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		_theme.set_icon(icon, &"HSlider", ImageTexture.new())


static func _scroll_bar() -> void:
	_theme.set_constant(&"scrollbar_h_separation", &"ScrollContainer", UiLook.GAP)
	_theme.set_stylebox(&"scroll", &"VScrollBar", _cut(_look.under, TINY, TINY))
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		_theme.set_stylebox(state, &"VScrollBar", _cut(_look.quiet, TINY, TINY))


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

static func _begin(font: Font, size: int) -> void:
	_look = UiLook.STYLE
	_theme = Theme.new()
	_theme.default_font = font
	_theme.default_font_size = size


static func _done() -> Theme:
	var made := _theme
	_theme = null
	return made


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


## Brushed on. sides, ends: how far it reaches past what is in it; left out: as the style says.
static func _paint(colour: Color, sides := -1.0, ends := -1.0) -> PaintBox:
	return PaintBox.make(_look, colour, _look.padding * 2.0 if sides < 0.0 else sides, float(_look.padding) if ends < 0.0 else ends)


## Cut out: for small things.
static func _cut(colour: Color, sides: float, ends: float) -> PaintBox:
	var box := PaintBox.make(_look, colour, sides, ends)
	box.kind = PaintBox.Kind.CUT
	box.wonk = minf(_look.wonk, 2.0)
	box.corner = maxf(_look.corner, minf(ends, 6.0))
	return box


static func _flat(colour: Color, padding: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.content_margin_left = padding * 2.0
	box.content_margin_right = padding * 2.0
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box


static func _nothing(margin: float) -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.set_content_margin_all(margin)
	return box
