class_name JoinScreen
extends UiScreen
## Joining a crew: by address, or by picking a Steam friend who is playing.
## The network layer fills the list: get_tree().call_group(JoinScreen.GROUP, &"show_friends", {target: name}).

const GROUP := &"join_screen"
const LONG := 3                             ## friends: more than this scroll

@onready var _address: UiTextField = %Address
@onready var _friends: UiMenu = %Friends


func _ready() -> void:
	super()
	add_to_group(GROUP)
	_address.text_submitted.connect(_join)
	_friends.chosen.connect(_join)
	(%Menu as UiMenu).chosen.connect(_chosen)


## friends: {what App.join takes: the friend's name}.
func show_friends(friends: Dictionary[StringName, String]) -> void:
	_friends.items = friends
	(%Scroll as Control).visible = not friends.is_empty()
	fit_list(%Scroll as ScrollContainer, friends.size() > LONG)
	(%NoFriends as Label).visible = friends.is_empty()


func _chosen(id: StringName) -> void:
	if id == &"join":
		_join(_address.text)
	else:
		close()


func _join(target: String) -> void:
	if target.strip_edges() == "":
		say("Type an address first.")
		return
	say("Joining...")
	App.join(target.strip_edges())
