class_name UiFade
## Something that shows for a moment and goes away by itself.


## Shows it now. seconds: until it fades (INF: it stays). last: what this returned the time before, or null.
static func show_for(what: CanvasItem, seconds: float, last: Tween) -> Tween:
	if last != null:
		last.kill()
	what.modulate.a = 1.0
	what.show()
	if seconds == INF:
		return null
	var tween := what.create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(what, ^"modulate:a", 0.0, UiLook.FADE)
	tween.tween_callback(what.hide)
	return tween
