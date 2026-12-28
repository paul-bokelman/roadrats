class_name UiScreen
extends CanvasLayer
## The base of every screen: a scene that inherits ui_screen.tscn and puts kit parts in Content.
## Adding it to the tree opens it; `close()` removes it. `push()` opens another on top and comes back to the same place after.

signal closed

const SCREENS := &"ui_screens"

@export var title := ""
@export var back_closes := true
@export var width := UiPanel.Width.NARROW
@export var tall := false   ## as high as the window, for a list that scrolls

static var _open: Array[UiScreen] = []

var _last_focus: Control
var _pushed := false        ## another screen waits underneath

@onready var content: VBoxContainer = %Content
@onready var _hints: UiHints = %Hints
@onready var _notice: UiNotice = %Notice


## True while any screen is up: the player's own movement and looking should wait.
static func any_open() -> bool:
	return not _open.is_empty()


func _enter_tree() -> void:
	_open.append(self)
	add_to_group(SCREENS)


func _exit_tree() -> void:
	_open.erase(self)


func _ready() -> void:
	UiDevice.watch(get_tree())
	if not _pushed:
		Audio.play(&"ui_open")
	(%Title as Label).text = title
	(%Title as Label).uppercase = UiLook.STYLE.capitals
	(%Title as Label).visible = title != ""
	(%Panel as UiPanel).width = width
	if tall:
		(%Panel as UiPanel).size_flags_vertical = Control.SIZE_EXPAND_FILL
	get_viewport().gui_focus_changed.connect(_focus_changed)
	_focus_start.call_deferred()
	_arrive.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not is_top():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
	elif get_viewport().gui_get_focus_owner() == null:
		for direction: StringName in UiNavigation.DIRECTIONS:
			if event.is_action_pressed(direction):
				_focus_start()


func is_top() -> bool:
	return not _open.is_empty() and _open.back() == self


## Esc or B.
func back() -> void:
	if back_closes:
		close()


func close() -> void:
	Audio.play(&"ui_back" if _pushed else &"ui_close")
	closed.emit()
	queue_free()


## Opens another screen in place of this one, until it closes.
func push(scene: PackedScene) -> UiScreen:
	var next := scene.instantiate() as UiScreen
	next.layer = layer + 1
	next._pushed = true
	next.closed.connect(_come_back)
	hide()
	get_parent().add_child(next)
	return next


## A short message at the bottom of the screen.
func say(message: String) -> void:
	_notice.say(message)


## For whoever doesn't know which screen is up: call_group(UiScreen.SCREENS, &"say_on_top", message).
func say_on_top(message: String) -> void:
	if is_top():
		say(message)


## For a list that can get long: then it scrolls and the screen is as high as the window. Short, the screen is as high as it.
func fit_list(list: ScrollContainer, is_long: bool) -> void:
	list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if is_long else ScrollContainer.SCROLL_MODE_DISABLED
	(%Panel as UiPanel).size_flags_vertical = Control.SIZE_EXPAND_FILL if is_long else Control.SIZE_SHRINK_CENTER


## Where the highlight starts. Screens can choose another place.
func first_focus() -> Control:
	return UiFocus.first_in(content)


## What comes in one after the other when it opens: the title, then every line of the content.
func arriving() -> Array[Control]:
	var parts: Array[Control] = [%Title as Label]
	for child: Node in content.get_children():
		if child is UiMenu:
			parts.append_array((child as UiMenu).get_children().map(func(line: Node) -> Control: return line as Control))
		elif child is Control:
			parts.append(child as Control)
	return parts


func _arrive() -> void:
	UiLively.slap(%Panel as Control)
	UiLively.arrive(arriving())


func _come_back() -> void:
	show()
	_focus_start()


func _focus_start() -> void:
	var target := _last_focus if is_instance_valid(_last_focus) and _last_focus.is_visible_in_tree() else first_focus()
	if visible and target:
		target.grab_focus()


func _focus_changed(control: Control) -> void:
	if not is_ancestor_of(control):
		return
	_last_focus = control
	var row := control as UiRow
	var now: Dictionary[StringName, String] = {&"ui_accept": "Pick"}
	if row:
		now = row.hints()
	if back_closes:
		now[&"ui_cancel"] = "Back"
	_hints.hints = now
