class_name StartScreen
extends UiScreen
## The words over the start menu (menu/): the title, one big Play, and a few small choices. The crew on the truck is the picture.
## Only the host has a Play; the others see whom they are waiting for.

signal play

const JOIN := preload("res://ui/screens/join_screen.tscn")
const INVITE := preload("res://ui/screens/invite_screen.tscn")
const SETTINGS := preload("res://ui/screens/settings_screen.tscn")

var _begun := false


func _ready() -> void:
	super()
	(%Play as UiButton).pressed.connect(play.emit)
	(%Invite as UiButton).pressed.connect(push.bind(INVITE))
	(%Join as UiButton).pressed.connect(push.bind(JOIN))
	(%Settings as UiButton).pressed.connect(push.bind(SETTINGS))
	(%Quit as UiButton).pressed.connect(func() -> void: get_tree().quit())


## Nobody has pressed Play yet.
func is_waiting() -> bool:
	return not _begun


## The run begins: the words go, but the player waits until the view has arrived.
func leave_off() -> void:
	_begun = true
	hide()
