class_name UiLook
extends RefCounted
## The named values behind the whole interface. What it looks like is STYLE (glove_box.tres); here are its measures, its
## timings and what boards in the world are written with. After a change here run
## tools/godot.sh --headless --path godot --script res://ui/theme/save_theme.gd

const STYLE: UiStyle = preload("res://ui/theme/glove_box.tres")

# Text sizes the style doesn't name
const LOGO := 150                       ## the name of the game, on the start menu
const PRESSED := 2                       ## pixels the dark under words on the world hangs below them
const LOGO_EDGE := 14                   ## dark round it
const LOGO_DROP := 7                    ## its shadow, down and to the side
const BIG_BUTTON := 58                  ## the one thing to press: Play
const COUNT := 96                       ## in play: the seconds of a countdown: read from the corner of an eye

# What the samples are looked at over (hud_sample --ground=sand): the brightest and the darkest there is
const GROUNDS: Dictionary[String, Color] = {"sand": Color("f0dcae"), "sky": Color("9fd0e6"), "night": Color("0a0d1a"), "grey": Color("4d4d4d")}

# Spacing and shape
const TIGHT := 4
const GAP := 8
const WIDE := 16
const EDGE := 32                       ## from the edge of the window, and inside a panel
const OUTLINE := 2
const DOT := 12                        ## small marks and the slider's track

# Sizes of parts
const PANEL_NARROW := 500
const PANEL_MIDDLE := 700                ## a question, or news: a few words in big letters
const PANEL_WIDE := 760
const NOTICE_WIDE := 640               ## a message longer than this goes on another line
const CONTROL_HEIGHT := 44
const VALUE_WIDTH := 300               ## the right half of a settings row
const NUMBER_WIDTH := 72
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
