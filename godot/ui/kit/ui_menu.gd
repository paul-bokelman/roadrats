class_name UiMenu
extends VBoxContainer
## A list of choices, one button each: `items` is {id: text}, `chosen` says which one.

signal chosen(id: StringName)

const BUTTON := preload("res://ui/kit/ui_button.tscn")

@export var items: Dictionary[StringName, String] = {}:
	set(value):
		items = value
		if is_node_ready():
			_build()
@export var wraps := false   ## down from the last goes to the first (only for a menu that is alone on its screen)


func _ready() -> void:
	_build()


func button(id: StringName) -> UiButton:
	return get_node_or_null(String(id).validate_node_name()) as UiButton


func _build() -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	for id: StringName in items:
		var made := BUTTON.instantiate() as UiButton
		made.name = String(id).validate_node_name()
		made.text = items[id]
		made.pressed.connect(func() -> void: chosen.emit(id))
		add_child(made)
	if wraps and get_child_count() > 1:
		var first := get_child(0) as UiButton
		var last := get_child(-1) as UiButton
		first.focus_neighbor_top = first.get_path_to(last)
		last.focus_neighbor_bottom = last.get_path_to(first)
