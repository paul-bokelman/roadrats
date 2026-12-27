class_name HudCarry
extends PanelContainer
## The corner for what you hold: what the buttons do with it, and below that its name and what it's worth.


func show_item(what: String, worth: int) -> void:
	(%What as Label).text = what
	(%Worth as Label).text = UiText.money(worth)
	(%Worth as Label).visible = worth > 0
	(%Item as Control).visible = not what.is_empty()
	_look()


func show_lines(lines: Array[UiKeyLine]) -> void:
	(%Keys as UiKeyList).show_lines(lines)
	(%Keys as Control).visible = not lines.is_empty()
	_look()


func _look() -> void:
	visible = (%Item as Control).visible or (%Keys as Control).visible
