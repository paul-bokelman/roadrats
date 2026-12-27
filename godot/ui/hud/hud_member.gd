class_name HudMember
extends HBoxContainer
## One of the crew: name, and a dot while they talk.


func show_member(member_name: String) -> void:
	(%Name as Label).text = member_name


func set_talking(talking: bool) -> void:
	(%Talking as PanelContainer).visible = talking
