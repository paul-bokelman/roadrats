class_name UiButton
extends Button
## A button: `text`, and `pressed` when it is used.

var words: String:          ## as they were given: `text` may show them in capitals
	get: return text if _shown.is_empty() else _words
	set(value):
		text = value
		_letter()

var _words := ""
var _shown := ""


func _ready() -> void:
	custom_minimum_size.y = UiLook.CONTROL_HEIGHT
	if theme_type_variation != &"Tab":
		alignment = HORIZONTAL_ALIGNMENT_LEFT          # (a list written down a page; the arrow stands before the word)
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS     # (a friend's name can be long)
	theme_changed.connect(_letter)
	_letter()
	UiFocus.wire(self)
	UiLively.wire(self)
	pressed.connect(Audio.play.bind(&"ui_select"))


## As the look writes its words: in capitals or not.
func _letter() -> void:
	if text != _shown:
		_words = text
	text = UiLook.STYLE.worded(_words)
	_shown = text
