class_name HudMember
extends HBoxContainer
## One of the crew: there only while he talks, or while something is wrong with him ("Left behind").

var _talks := false


func show_member(member_name: String, state := "") -> void:
	(%Name as Label).text = member_name
	(%State as Label).text = state
	(%State as Label).visible = not state.is_empty()
	_look()


func set_talking(talking: bool) -> void:
	_talks = talking
	(%Talking as PanelContainer).visible = talking
	_look()


func _look() -> void:
	visible = _talks or (%State as Label).visible
