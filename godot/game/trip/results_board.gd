class_name ResultsBoard
extends UiScreen
## How the run ended: RunEnding as it is, line by line.

signal again
signal leave

@onready var _lines: GridContainer = %Lines
@onready var _menu: UiMenu = %Menu


## decides: he can start the next one; the others wait for him.
func show_ending(ending: RunEnding, decides: bool) -> void:
	(%Title as Label).text = "Delivered" if ending.is_delivered() else "Not delivered"
	for line: RunEnding.Line in ending.lines:
		_say(line.label, &"QuietText")
		_say(line.value)
		_say(str(line.points) if ending.is_delivered() else "", &"GoodText")
	if ending.is_delivered():
		_say(ending.rank, &"HeadingText")
		_say("")
		_say(str(ending.total), &"HeadingText")
	if decides:
		_menu.items = {&"again": "Drive again", &"leave": "Leave"}
	else:
		_menu.items = {&"leave": "Leave"}
	(%Waiting as Label).visible = not decides
	_menu.chosen.connect(func(id: StringName) -> void: (again if id == &"again" else leave).emit())


func _say(words: String, kind := &"") -> void:
	var label := Label.new()
	label.text = words
	label.theme_type_variation = kind
	_lines.add_child(label)
