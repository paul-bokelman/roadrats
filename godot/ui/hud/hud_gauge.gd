class_name HudGauge
extends Control
## A short bar that is more or less full. As high as the words beside it.

const LONG := 5.0                       ## times as wide as the words are high
const HIGH := 0.55                      ## of their height

var _share := 0.0
var _bad := false


## share: 0 to 1. bad: something has to be done.
func show_share(share: float, bad: bool) -> void:
	if absf(share - _share) > 0.004 or bad != _bad:
		_share = clampf(share, 0.0, 1.0)
		_bad = bad
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2(UiLook.GAP + UiLook.SMALL * LONG, UiLook.SMALL)


func _draw() -> void:
	var look := UiLook.STYLE
	var high := size.y * HIGH
	var box := Rect2(UiLook.GAP, (size.y - high) * 0.5, size.x - UiLook.GAP, high)      # (clear of its word)
	draw_rect(box.grow(UiLook.OUTLINE), look.under)
	draw_rect(box, look.field)
	draw_rect(Rect2(box.position, Vector2(box.size.x * _share, high)), look.bad if _bad else look.accent)
