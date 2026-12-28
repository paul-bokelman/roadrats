class_name UiNotice
extends PanelContainer
## A short message on a strip of masking tape, slapped on a little askew; it comes and goes by itself, and a long one wraps.
## A new one replaces the one showing. With a key, it begins with that key's cap: "[E] get in".

var _tween: Tween

@onready var _words: Label = %Words


func _ready() -> void:
	UiLively.askew(self, -1.0)
	hide()


func say(message: String, time := UiLook.NOTICE_TIME, key := &"") -> void:
	(%Key as UiKey).visible = not key.is_empty()
	if not key.is_empty():
		(%Key as UiKey).action = key
	_words.text = message
	_words.autowrap_mode = TextServer.AUTOWRAP_OFF
	_words.custom_minimum_size.x = minf(_words.get_minimum_size().x, UiLook.NOTICE_WIDE)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tween = UiFade.show_for(self, time, _tween)
	UiLively.slap(self)
