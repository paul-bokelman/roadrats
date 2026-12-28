class_name StartScreen
extends UiScreen
## The words of the start menu (menu/): the name, one big Play on a board of its own, and a few small choices on scraps. The crew on the truck is the picture.
## Only the host has a Play; the others see whom they are waiting for.

signal play
signal invites
signal dresses(screen: OutfitScreen)      ## he opened it: show him, and answer it

const OUTFIT := preload("res://ui/screens/outfit_screen.tscn")
const SETTINGS := preload("res://ui/screens/settings_screen.tscn")

const NAME := "Road Rats"                  ## a working title
const ON_THE_WORLD := preload("res://ui/theme/hud_theme.tres")

var _begun := false
var _sign: UiWorldSign                     ## null: the choices are on the cardboard on the screen
var _on_sign: Array[UiButton] = []         ## by its lines


func _ready() -> void:
	super()
	set_process(false)
	(%Logo as Label).text = NAME.replace(" ", "\n")
	wait_for("" if Net.is_host() else Net.players[Net.HOST].name if Net.players.has(Net.HOST) else "the host")
	(%Play as UiButton).pressed.connect(play.emit)
	(%Invite as UiButton).pressed.connect(invites.emit)
	(%Outfit as UiButton).pressed.connect(func() -> void: dresses.emit(push(OUTFIT) as OutfitScreen))
	(%Settings as UiButton).pressed.connect(func() -> void: (push(SETTINGS) as SettingsScreen).is_from_menu())
	(%Quit as UiButton).pressed.connect(func() -> void: get_tree().quit())


## Who can press Play. "": this player himself.
func wait_for(host_name: String) -> void:
	var decides := host_name.is_empty()
	(%Play as Control).visible = decides
	(%Invite as Control).visible = decides
	(%Waiting as Label).visible = not decides
	(%Waiting as Label).text = "Waiting for %s to start." % host_name
	if _sign != null:
		_letter()


## From now on the name and the choices are painted on this sign in the world, and the buttons lie over them, unseen.
func paint_on(board: UiWorldSign) -> void:
	_sign = board
	(%Logo as Control).hide()
	(%Panel as Control).theme = ON_THE_WORLD
	(%Panel as Control).theme_type_variation = &"HudPanel"
	for button: UiButton in _choices():
		button.reparent(%Spots)
		button.theme_type_variation = &"Unseen"
		button.focus_entered.connect(func() -> void: _sign.lit = _on_sign.find(button))
	_letter()
	set_process(true)


func first_focus() -> Control:
	return super() if _sign == null else _on_sign[0]


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not visible:
		return
	for i in _on_sign.size():
		var spot := _sign.rect_of(i, camera)
		_on_sign[i].position = spot.position
		_on_sign[i].size = spot.size


func _choices() -> Array[UiButton]:
	return [%Play as UiButton, %Invite as UiButton, %Outfit as UiButton, %Settings as UiButton, %Quit as UiButton]


func _letter() -> void:
	_on_sign = _choices().filter(func(button: UiButton) -> bool: return button.visible)
	var waits := %Waiting as Label
	var small := PackedStringArray(_on_sign.map(func(button: UiButton) -> String: return UiLook.STYLE.worded(button.words)))
	var big := ""
	if (%Play as Control).visible:         # (the one thing to do has a board of its own)
		big = small[0]
		small.remove_at(0)
	_sign.show_words(UiLook.STYLE.worded(NAME), big, small, waits.text if waits.visible else "")
	waits.hide()


## Nobody has pressed Play yet.
func is_waiting() -> bool:
	return not _begun


## The run begins: the words go, whatever he had open too, but the player waits until the view has arrived.
func leave_off() -> void:
	_begun = true
	set_process(false)
	if _sign != null:
		_sign.lit = -1
	for other: Node in get_tree().get_nodes_in_group(SCREENS):
		if other != self:
			other.queue_free()
	hide()
