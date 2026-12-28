class_name UiKeyList
extends VBoxContainer
## What the buttons do now, under each other, a line each (UiKeyLine). Built again only when it says something else.

const KEY := preload("res://ui/kit/ui_key.tscn")

@export var keys_last := false     ## the keys under each other at the right edge, for a corner of the screen
@export var big := false           ## in marker: the one thing he looks at

var lines: Array[UiKeyLine] = []


func show_lines(now: Array[UiKeyLine]) -> void:
	if _same(now):
		return
	lines = now
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	for line: UiKeyLine in lines:
		add_child(_row(line))


func _same(now: Array[UiKeyLine]) -> bool:
	if now.size() != lines.size():
		return false
	for i in now.size():
		if not now[i].is_like(lines[i]):
			return false
	return true


func _row(line: UiKeyLine) -> Control:
	var words := Label.new()
	words.text = line.words
	if line.action.is_empty():
		words.theme_type_variation = &"SmallText"
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if keys_last else HORIZONTAL_ALIGNMENT_LEFT
		return words
	if big:
		words.theme_type_variation = &"HeadingText"
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END if keys_last else BoxContainer.ALIGNMENT_BEGIN
	var key := _key(line)
	words.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if line.hold else Control.SIZE_SHRINK_CENTER
	for part: Control in ([words, key] if keys_last else [key, words]):
		row.add_child(part)
	return row


## "hold" stands under the key, as on the key itself.
func _key(line: UiKeyLine) -> Control:
	var cap := KEY.instantiate() as UiKey
	cap.action = line.action
	var column := VBoxContainer.new()
	column.theme_type_variation = &"TightColumn"
	column.custom_minimum_size.x = UiLook.KEY_COLUMN
	cap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(cap)
	if line.hold:
		var how := Label.new()
		how.text = "hold"
		how.theme_type_variation = &"SmallText"
		how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(how)
	return column
