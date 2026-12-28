class_name UiStyle
extends Resource
## The look of the whole interface: colours, lettering, shapes, movement. There is one, glove_box.tres; code finds it as
## UiLook.STYLE. After a change: tools/godot.sh --headless --path godot --script res://ui/theme/save_theme.gd

@export_group("On the world")
@export var shade := Color("2b243699")       ## over the game, behind a screen
@export var text := Color("fff8e6")          ## marker on glass: words with nothing behind them but the game
@export var quiet := Color("d8cbb0")
@export var under := Color("2b2436")         ## the dark round such words, and the shadow under paper
@export var good := Color("a6e07c")
@export var warning := Color("ad5c3d")         ## (the look's rust: it reads on pale sand and at night)
@export var bad := Color("ff7a63")

@export_group("Paper and pens")
@export var paper := Color("efe3c2")         ## the back of a road map
@export var paper_lit := Color("fbf6e6")     ## a receipt, a photo's edge, a key
@export var card := Color("c9a06c")          ## torn cardboard
@export var tape := Color("dcc98df0")        ## masking tape
@export var ink := Color("2b221d")           ## the marker
@export var pencil := Color("6d5d4b")        ## what is written small, and ruled lines
@export var accent := Color("ffd53d")        ## a highlighter over the one you are on
@export var grease := Color("d8432b")        ## the red grease pencil: arrows, ticks, stamps
@export var wood := Color("8a6444")          ## a sign in the world: its posts
@export var sign_paint := Color("c8472e")    ## and what its planks were painted with
@export var good_ink := Color("3d7a3a")
@export var warning_ink := Color("b3601a")
@export var bad_ink := Color("b3301f")

@export_group("Lettering")
@export var big_font: Font                   ## the marker
@export var font: Font                       ## the pen
@export_range(30, 110, 1) var title_size := 66
@export_range(16, 48, 1) var button_size := 34
@export_range(14, 32, 1) var body_size := 23
@export_range(12, 26, 1) var small_size := 19
@export_range(0, 14, 1) var text_edge := 6     ## dark round words that stand on the world itself
@export var capitals := true                   ## titles and buttons

@export_group("Shape")
@export_range(0.0, 12.0, 0.5) var wonk := 4.0       ## how far a corner strays, pixels
@export_range(0.0, 24.0, 0.5) var corner := 3.0
@export_range(0.0, 12.0, 0.5) var thick := 5.0      ## how far a shadow falls
@export_range(0.0, 1.0, 0.05) var creases := 0.6    ## how much a sheet's folds show
@export_range(0.0, 4.0, 0.1) var crooked := 1.1     ## degrees a sheet is stuck on askew
@export_range(4, 24, 1) var padding := 8

@export_group("Movement")
@export_range(0.0, 0.3, 0.01) var grow := 0.04        ## the control you land on
@export_range(0.0, 8.0, 0.25) var tilt := 1.25        ## degrees
@export_range(0.02, 0.6, 0.01) var react_seconds := 0.12
@export_range(0.02, 1.0, 0.01) var enter_seconds := 0.26
@export_range(0.0, 0.2, 0.005) var stagger := 0.03    ## between one part arriving and the next
@export_range(0.0, 20.0, 0.5) var flop := 7.0         ## degrees a sheet turns while it is slapped on


func worded(words: String) -> String:
	return words.to_upper() if capitals else words
