class_name InviteScreen
extends UiScreen
## Asking friends in. Over Steam: whoever is online, asked by picking them. Without Steam: the address they
## type in Join a friend. The game flow (game/) fills the list: get_tree().call_group(InviteScreen.GROUP, &"show_friends", {id: name}).

const GROUP := &"invite_screen"
const LONG := 8                             ## friends: more than this scroll

var _asked: Dictionary[StringName, bool] = {}

@onready var _friends: UiMenu = %Friends


func _ready() -> void:
	super()
	add_to_group(GROUP)
	_friends.chosen.connect(_ask)
	(%Menu as UiMenu).chosen.connect(func(_id: StringName) -> void: close())
	_show_way()
	Net.session_started.connect(_show_way)         # (Steam takes a moment to open the game)


func _show_way() -> void:
	var by_steam := Net.can_invite()
	(%Scroll as Control).visible = by_steam
	(%Nobody as Label).visible = by_steam
	(%ByAddress as Control).visible = not by_steam
	var addresses := Net.addresses()
	(%Address as Label).text = "  or  ".join(addresses) if not addresses.is_empty() else "This computer isn't on a network."


## friends: {their Steam id: their name}.
func show_friends(friends: Dictionary[StringName, String]) -> void:
	var lines: Dictionary[StringName, String] = {}
	for id: StringName in friends:
		lines[id] = "%s: asked" % friends[id] if _asked.has(id) else friends[id]
	_friends.items = lines
	fit_list(%Scroll as ScrollContainer, friends.size() > LONG)
	(%Nobody as Label).visible = friends.is_empty()


func _ask(id: StringName) -> void:
	if _asked.has(id):
		return
	if not Net.invite(String(id).to_int()):
		say("Steam couldn't ask them. Try again.")
		return
	_asked[id] = true
	_friends.button(id).words = "%s: asked" % _friends.items[id]
