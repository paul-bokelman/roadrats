class_name LoadingCover
extends CanvasLayer
## Hides the game while a place loads, the start menu's too. Screens open on top of it.

var _tween: Tween                       ## it is going away
var _covers := 0                        ## counts them: who hides one checks it is still his


func cover(words: String) -> void:
	(%Words as Label).text = words
	_covers += 1
	if _tween != null:
		_tween.kill()
	(%Root as Control).show()
	show()


## Goes away, softly.
func lift() -> void:
	_tween = UiFade.show_for(%Root as Control, 0.0, _tween)


## Dark for a moment, unless something else covers the game meanwhile.
func blink(seconds: float) -> void:
	cover("")
	var mine := _covers
	await get_tree().create_timer(seconds).timeout
	if mine == _covers:
		hide()
