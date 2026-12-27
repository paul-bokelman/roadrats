class_name SettingsScreen
extends UiScreen
## The player's options. Each row's `key` is the name of a value in the Settings autoload; changes apply at once.

const KEY_ROW := preload("res://ui/kit/ui_key_row.tscn")
const CREDITS := preload("res://ui/screens/credits_screen.tscn")
const JOIN := preload("res://ui/screens/join_screen.tscn")
const BINDINGS := &"key_bindings"


var _from_menu := false


func _ready() -> void:
	super()
	for child: Node in (%List as Node).get_children():
		var row := child as UiRow
		if row:
			row.value = Settings.get(row.key)
			row.changed.connect(func(value: Variant) -> void: Settings.set(row.key, value))
	(%Renderer as UiChoice).changed.connect(func(_value: Variant) -> void: offer_restart(RenderingServer.get_current_rendering_method()))
	for action: StringName in KeyBindings.actions():
		var row := KEY_ROW.instantiate() as UiKeyRow
		row.text = KeyBindings.title_of(action)
		row.key = action
		row.changed.connect(_rebind.bind(action))
		(%KeyRows as Node).add_child(row)
	(%Keys as Label).visible = (%KeyRows as Node).get_child_count() > 0
	_show_keys()
	Settings.changed.connect(_setting_changed)
	(%Reset as UiButton).pressed.connect(_ask_reset)
	(%Credits as UiButton).pressed.connect(push.bind(CREDITS))
	(%Join as UiButton).pressed.connect(push.bind(JOIN))
	(%Back as UiButton).pressed.connect(close)
	_make_pages()


## Opened from the start menu: nobody is in the middle of anything, so he can go to a friend's game, or start the game again.
func is_from_menu() -> void:
	_from_menu = true
	(%Join as Control).show()


## A page for every heading of the list, and the heading goes on its tab.
func _make_pages() -> void:
	var tabs := UiTabs.new()
	var titles := PackedStringArray()
	var pages: Array[Array] = []
	for child: Node in (%List as Node).get_children():
		var line := child as Control
		if line.theme_type_variation == &"HeadingText":
			titles.append((line as Label).text)
			pages.append([])
			line.hide()
		else:
			pages[-1].append(line)
	content.add_child(tabs)
	content.move_child(tabs, 0)
	tabs.turned.connect(_show_page.bind(pages))
	tabs.set_pages(titles)


func _show_page(which: int, pages: Array[Array]) -> void:
	var shown: Array[Control] = []
	for i in pages.size():
		for line: Control in pages[i]:
			line.visible = i == which
			if line.visible:
				shown.append(line)
	UiLively.arrive(shown)
	if is_node_ready():
		UiFocus.first_in(%List as Node).grab_focus()


func _rebind(code: Variant, action: StringName) -> void:
	Settings.key_bindings = KeyBindings.assign(Settings.key_bindings, action, code as String)
	_show_keys()


func _show_keys() -> void:
	for row: UiKeyRow in (%KeyRows as Node).get_children():
		row.value = KeyBindings.code_of(row.key)


func _setting_changed(key: StringName) -> void:
	if key == BINDINGS:
		_show_keys()
		return
	for child: Node in (%List as Node).get_children():
		var row := child as UiRow
		if row and row.key == key:
			row.value = Settings.get(key)


func _ask_reset() -> void:
	UiConfirm.ask(self, "Reset everything?", "Reset", Settings.reset, "All settings and keys go back to how they came.")


## The renderer only changes when the game starts. Nobody is taken out of a game or away from friends for it.
## running: what draws now, by Godot's name.
func offer_restart(running: String) -> void:
	if running == RendererChoice.METHODS[Settings.renderer]:
		return
	if running not in RendererChoice.METHODS:
		say("This computer can't run either: its graphics driver is too old.")
	elif (App.place == App.MENU or _from_menu) and Net.is_alone():
		UiConfirm.ask(self, "Restart now?", "Restart now", _restart,
				"The renderer changes when the game starts. Cancel to keep playing: it changes next time.")
	else:
		say("The renderer changes the next time you start the game.")


func _restart() -> void:
	if not Settings.restart():
		say("The game couldn't restart. The renderer changes the next time you start it.")
