class_name UiHints
extends HBoxContainer
## A row of what the buttons do now: `hints` is {action: words}.

const KEY := preload("res://ui/kit/ui_key.tscn")

@export var hints: Dictionary[StringName, String] = {}:
	set(value):
		if value != hints or get_child_count() == 0:
			hints = value
			_build()


func _build() -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	for action: StringName in hints:
		var pair := HBoxContainer.new()
		var cap := KEY.instantiate() as UiKey
		cap.action = action
		var words := Label.new()
		words.text = hints[action]
		words.theme_type_variation = &"SmallText"
		pair.add_child(cap)
		pair.add_child(words)
		add_child(pair)
