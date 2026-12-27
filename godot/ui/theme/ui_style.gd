class_name UiStyle
extends Resource
## The look of the whole interface: colours, lettering, shapes, movement. There is one, sign_painter.tres; code finds it as
## UiLook.STYLE. Tune it in the UI lab (tools/ui_lab.sh), which saves it and the themes made from it.

@export_group("Colours")
@export var shade := Color("120f2ad0")       ## over the game, behind a screen
@export var text := Color("f1e6cf")
@export var quiet := Color("a79fbd")
@export var field := Color("2f2a4a")         ## a control at rest
@export var field_lit := Color("423a63")
@export var under := Color("17132b")         ## the side of a shape, below it
@export var accent := Color("e0a532")        ## the one you are on, and what is filled
@export var accent_text := Color("2a1c33")
@export var good := Color("8ccf86")
@export var warning := Color("f0994f")
@export var bad := Color("ee6f62")

@export_group("Lettering")
@export var big_font: Font
@export var font: Font
@export_range(30, 110, 1) var title_size := 64
@export_range(16, 48, 1) var button_size := 28
@export_range(14, 32, 1) var body_size := 21
@export_range(12, 26, 1) var small_size := 17
@export_range(0, 14, 1) var text_edge := 7     ## dark round words that stand on the world itself
@export var capitals := true                   ## titles and buttons

@export_group("Shape")
@export var kind := PaintBox.Kind.BRUSH
@export_range(0.0, 12.0, 0.5) var wonk := 3.0       ## how far a corner strays, pixels
@export_range(0.0, 30.0, 0.5) var rough := 14.0     ## how worn the edges are
@export_range(0.0, 24.0, 0.5) var corner := 4.0
@export_range(0.0, 12.0, 0.5) var thick := 4.0      ## how much of its side shows below
@export_range(0.0, 1.0, 0.05) var streaks := 0.5
@export_range(4, 24, 1) var padding := 9

@export_group("Movement")
@export_range(0.0, 0.3, 0.01) var grow := 0.05        ## the control you land on
@export_range(0.0, 8.0, 0.25) var tilt := 1.5         ## degrees
@export_range(0.02, 0.6, 0.01) var react_seconds := 0.12
@export_range(0.02, 1.0, 0.01) var enter_seconds := 0.24
@export_range(0.0, 0.2, 0.005) var stagger := 0.035   ## between one part arriving and the next
@export_range(0.1, 2.0, 0.05) var swing_seconds := 0.5  ## the start menu's camera, from choice to choice
@export_range(0.0, 2.0, 0.05) var sway := 1.0         ## how much the hanging boards give when it moves



func worded(words: String) -> String:
	return words.to_upper() if capitals else words
