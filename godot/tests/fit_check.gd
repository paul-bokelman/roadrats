class_name FitCheck
extends RefCounted
## What is wrong with how words fit: a part that leaves the window or the board, words that are cut off, a screen that is
## stretched. For tests of anything with words on it.

const SLACK := 1.5                                ## pixels


## may_end: a button with this in it may end in dots.
static func problems(root: Node, window: Rect2, may_end := "") -> PackedStringArray:
	var found := PackedStringArray()
	window = window.grow(SLACK)
	for node: Node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or _scrolls(control):
			continue
		if not window.encloses(control.get_global_rect()):
			found.append("%s leaves the window: %s" % [root.get_path_to(control), control.get_global_rect()])
		if control is UiPanel and control.size.x > UiPanel.WIDTHS[(control as UiPanel).width] + SLACK:
			found.append("something in it makes the screen %d wide" % int(control.size.x))
	for node: Node in root.find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_visible_in_tree():
			continue
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			if _long(label, label.text) > label.size.x + SLACK:
				found.append("'%s' is cut off" % label.text)
		elif label.get_visible_line_count() < label.get_line_count():
			found.append("'%s' loses lines" % label.text)
	for node: Node in root.find_children("*", "UiButton", true, false):
		var button := node as UiButton
		if not button.is_visible_in_tree() or (not may_end.is_empty() and may_end in button.words):      # (a name may end in dots)
			continue
		var room := button.size.x - button.get_theme_stylebox(&"normal").get_minimum_size().x
		if _long(button, button.text) > room + SLACK:
			found.append("the button '%s' is cut off" % button.text)
	return found


static func _long(control: Control, text: String) -> float:
	return control.get_theme_font(&"font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, control.get_theme_font_size(&"font_size")).x


## What is in a list that scrolls may be out of sight, but not to the side.
static func _scrolls(control: Control) -> bool:
	var above := control.get_parent()
	while above != null:
		var list := above as ScrollContainer
		if list != null and list.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return control.size.x <= list.size.x + SLACK
		above = above.get_parent()
	return false
