class_name HudMember
extends HBoxContainer
## One of the crew: name, what is wrong with them, and a dot while they talk.


func show_member(member_name: String, state := "") -> void:
	(%Name as Label).text = member_name
	(%State as Label).text = state
	(%State as Label).visible = not state.is_empty()


func set_talking(talking: bool) -> void:
	(%Talking as PanelContainer).visible = talking
