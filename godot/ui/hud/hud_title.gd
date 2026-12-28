class_name HudTitle
extends VBoxContainer
## The one big moment of a run, lettered across the sky while the game goes on: a few words in marker that come a letter at
## a time, a smaller line under them a moment later, and then both are gone.

const A_LETTER := 0.07                  ## seconds
const UNDER_AFTER := 0.5
const UNDER_TAKES := 0.4
const STAYS := 3.0
const CROOKED := -3.0                   ## degrees, like the sign's boards

var _fade: Tween
var _typing: Tween


func _ready() -> void:
	UiLively.askew(self, CROOKED)


func show_words(words: String, under: String) -> void:
	var big := %Big as Label
	var small := %Under as Label
	big.text = UiLook.STYLE.worded(words)
	big.visible_characters = 0
	small.text = under
	small.visible_ratio = 0.0
	small.visible = not under.is_empty()
	if _typing != null:
		_typing.kill()
	var takes := A_LETTER * big.text.length()
	_typing = create_tween()
	_typing.tween_property(big, ^"visible_characters", big.text.length(), takes)
	_typing.tween_interval(UNDER_AFTER)
	_typing.tween_property(small, ^"visible_ratio", 1.0, UNDER_TAKES)
	_fade = UiFade.show_for(self, takes + UNDER_AFTER + UNDER_TAKES + STAYS, _fade)
