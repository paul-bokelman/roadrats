class_name HudCrew
extends PanelContainer
## The rest of the crew, a line for each who is talking or in trouble. Nobody: nothing.

const MEMBER := preload("res://ui/hud/hud_member.tscn")

var _members: Dictionary[int, HudMember] = {}


func set_member(id: int, member_name: String, state := "") -> void:
	if not _members.has(id):
		_members[id] = MEMBER.instantiate() as HudMember
		(%Members as Node).add_child(_members[id])
	_members[id].show_member(member_name, state)
	show()


func remove_member(id: int) -> void:
	if _members.has(id):
		_members[id].queue_free()
		_members.erase(id)
	visible = not _members.is_empty()


func set_talking(id: int, talking: bool) -> void:
	if _members.has(id):
		_members[id].set_talking(talking)
