class_name CreditsScreen
extends UiScreen
## Whose work is in the game, as their licences ask: who, what, which licence, what was changed. A plain page that scrolls.
## The music here is every CC BY line of audio/CREDITS.md; a test compares them.

const MUSIC: Array[String] = [
	"\"Desert Wind\", \"Sundown In Twang Town\", \"Desert Soul\" and \"Ranchero\" by Mr Smith. CC BY 4.0",
	"\"Lap Steel Blue\" by Neil Fernandes. CC BY 4.0",
	"\"Week One\", \"Week Two\", \"Week Seventeen\", \"Week Twelve\", \"Week Thirteen\" and \"Week Twenty Three\" by Ben von Wildenhaus. CC BY 3.0",
	"\"En croisière\" and \"Apprenons le cha-cha-cha\" by Juanitos. CC BY 2.0 FR",
]
const MUSIC_NOTE := "From freemusicarchive.org. We cut and levelled all of it, and made most of it sound like a small speaker."
const LICENCES := "creativecommons.org/licenses/by/4.0\ncreativecommons.org/licenses/by/3.0\ncreativecommons.org/licenses/by/2.0/fr"
const FONTS: Array[String] = [
	"Caveat Brush. Copyright 2015 Google Inc. SIL Open Font License 1.1",
	"Patrick Hand. Copyright 2010-2012 Patrick Wagesreiter. SIL Open Font License 1.1",
	"Lilita One (the signs along the road). Copyright 2011 Juan Montoreano. SIL Open Font License 1.1",
]
const FONTS_NOTE := "openfontlicense.org"
const STEP := 90                            ## pixels a press scrolls

@onready var _scroll: ScrollContainer = %Scroll


func _ready() -> void:
	super()
	_part("Music", MUSIC, [MUSIC_NOTE, LICENCES])
	_part("Lettering", FONTS, [FONTS_NOTE])
	_part("Made with", ["Godot Engine. Its licence:"], [Engine.get_license_text()])
	_part("Steam", ["GodotSteam. Copyright 2015-Current GP Garcia, Chris Ridenour, and Contributors. MIT License, with the words above."], [])
	(%Back as UiButton).pressed.connect(close)


## There is only one button, so up and down turn the page.
func _unhandled_input(event: InputEvent) -> void:
	for way: StringName in [&"ui_up", &"ui_down"]:
		if is_top() and event.is_action_pressed(way, true):
			get_viewport().set_input_as_handled()
			_scroll.scroll_vertical += STEP if way == &"ui_down" else -STEP
			return
	super(event)


func _part(title_: String, lines: Array[String], small: Array[String]) -> void:
	_say(title_, &"HeadingText")
	for line: String in lines:
		_say(line, &"")
	for line: String in small:
		_say(line, &"SmallText")


func _say(words: String, kind: StringName) -> void:
	var label := Label.new()
	label.text = words
	label.theme_type_variation = kind
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(%List as Node).add_child(label)
