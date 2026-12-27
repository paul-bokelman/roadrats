class_name UiKeyLine
extends RefCounted
## What one button would do: "Drop" and its key. One verb, two words at most. Shown by a UiKeyList.

var words := ""
var action: StringName = &""       ## empty: only a remark, small and quiet ("needs two to lift")
var hold := false                  ## held down, not tapped


static func make(says: String, on: StringName = &"", held := false) -> UiKeyLine:
	var line := UiKeyLine.new()
	line.words = says
	line.action = on
	line.hold = held
	return line


func is_like(other: UiKeyLine) -> bool:
	return words == other.words and action == other.action and hold == other.hold
