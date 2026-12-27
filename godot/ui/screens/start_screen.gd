class_name StartScreen
extends UiScreen
## The words over the start menu (menu/): the title, one big Play, and a few small choices. The crew on the truck is the picture.
## Only the host has a Play; the others see whom they are waiting for.

signal play
signal dresses(screen: OutfitScreen)      ## he opened it: show him, and answer it

const OUTFIT := preload("res://ui/screens/outfit_screen.tscn")
const JOIN := preload("res://ui/screens/join_screen.tscn")
const INVITE := preload("res://ui/screens/invite_screen.tscn")
const SETTINGS := preload("res://ui/screens/settings_screen.tscn")

var _begun := false


func _ready() -> void:
	super()
	wait_for("" if Net.is_host() else Net.players[Net.HOST].name if Net.players.has(Net.HOST) else "the host")
	(%Play as UiButton).pressed.connect(play.emit)
	(%Invite as UiButton).pressed.connect(push.bind(INVITE))
	(%Join as UiButton).pressed.connect(push.bind(JOIN))
	(%Outfit as UiButton).pressed.connect(func() -> void: dresses.emit(push(OUTFIT) as OutfitScreen))
	(%Settings as UiButton).pressed.connect(push.bind(SETTINGS))
	(%Quit as UiButton).pressed.connect(func() -> void: get_tree().quit())


## Who can press Play. "": this player himself.
func wait_for(host_name: String) -> void:
	var decides := host_name.is_empty()
	(%Play as Control).visible = decides
	(%Friends as Control).visible = decides
	(%Waiting as Label).visible = not decides
	(%Waiting as Label).text = "Waiting for %s to start." % host_name


## Nobody has pressed Play yet.
func is_waiting() -> bool:
	return not _begun


## The run begins: the words go, whatever he had open too, but the player waits until the view has arrived.
func leave_off() -> void:
	_begun = true
	for other: Node in get_tree().get_nodes_in_group(SCREENS):
		if other != self:
			other.queue_free()
	hide()
