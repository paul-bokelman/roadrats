class_name FriendList
extends Timer
## Keeps the Steam friends on the Join and Invite screens up to date while one is open. Steam starts with them,
## not with the game: that is when friends see you playing.

const EVERY := 1.0

var _shown: Dictionary[StringName, String] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # (alone, the pause menu stops the game)
	timeout.connect(_look)
	start(EVERY)


func _look() -> void:
	var joining := get_tree().get_first_node_in_group(JoinScreen.GROUP) != null
	var inviting := get_tree().get_first_node_in_group(InviteScreen.GROUP) != null
	if not joining and not inviting:
		_shown = {}
		return
	if not Game.may_use_steam():
		return
	var friends: Dictionary[StringName, String] = {}
	for friend: NetFriend in Net.friends():
		if inviting:
			friends[StringName(str(friend.id))] = friend.name
		elif not friend.target.is_empty():
			friends[StringName(friend.target)] = friend.name
	if friends != _shown:                       # (only then: the list is built again, and the highlight with it)
		_shown = friends
		get_tree().call_group(InviteScreen.GROUP if inviting else JoinScreen.GROUP, &"show_friends", friends)
