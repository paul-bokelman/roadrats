class_name UiLook
extends RefCounted
## The named values behind the whole interface. What it looks like is STYLE (sign_painter.tres); here are its measures, its
## timings and what boards in the world are written with. After a change here run
## tools/godot.sh --headless --path godot --script res://ui/theme/save_theme.gd

const STYLE: UiStyle = preload("res://ui/theme/sign_painter.tres")

# Interface in the world (WorldBoard): what it is written on and with. 
const CHALK: Dictionary[StringName, Color] = {
	&"board": Color("3d4f4c"), &"text": Color("f3ead2"), &"quiet": Color("b4bfac"), &"accent": Color("f2c14e"),
	&"good": Color("a5d98f"), &"warning": Color("f5b566"), &"bad": Color("f59482"), &"rule": Color("8a988a"), &"lit": Color("4f625d")}
const PAPER: Dictionary[StringName, Color] = {
	&"board": Color("dccda6"), &"text": Color("41303f"), &"quiet": Color("77604f"), &"accent": Color("a8433c"),
	&"good": Color("3f6f4a"), &"warning": Color("a35718"), &"bad": Color("a02f2c"), &"rule": Color("b09a72"), &"lit": Color("ecdfbd")}

# Text sizes on boards (a screen's and the HUD's are the style's)
const SMALL := 16
const BODY := 20
const HEADING := 24
const TITLE := 38
const LOGO := 124                       ## the name of the game, on the start menu
const LOGO_EDGE := 16                   ## dark round it
const LOGO_DROP := 7                    ## its shadow, down and to the side
const BIG_BUTTON := 50                  ## the one thing to press: Play
const COUNT := 84                       ## in play: the seconds of a countdown: read from the corner of an eye

# Spacing and shape
const TIGHT := 4
const GAP := 8
const WIDE := 16
const EDGE := 32                       ## from the edge of the window, and inside a panel
const OUTLINE := 2
const DOT := 12                        ## small marks and the slider's track

# Sizes of parts
const PANEL_NARROW := 420
const PANEL_MIDDLE := 700                ## a question, or news: a few words in big letters
const PANEL_WIDE := 760
const NOTICE_WIDE := 640               ## a message longer than this goes on another line
const CONTROL_HEIGHT := 44
const VALUE_WIDTH := 300               ## the right half of a settings row
const NUMBER_WIDTH := 72
const GAUGE_WORD := 46                  ## "Gas" and "Heat", before their bars
const KEY_COLUMN := 34                  ## keys under each other: the narrowest
const POWER_RADIUS := 66.0              ## the stroke that shows how far a throw is wound up
const POWER_THIN := 5.0                 ## at its foot
const POWER_THICK := 17.0               ## at its head
const POWER_SPAN := 1.5                 ## radians of it
const DOT_RADIUS := 3.0                 ## the crosshair
const DOT_EDGE := 1.5                   ## dark round it, so it shows on a light wall

# Timings, in seconds
const FADE := 0.15
const NOTICE_TIME := 4.0
const REPEAT_WAIT := 0.38              ## before a held direction repeats
const REPEAT_EVERY := 0.085
