class_name ResultsScreen
extends UiScreen
## How the run ended: five lines and what each was worth, the sum and what that makes of you. The group photo lies beside it.

signal again
signal leave

const POINTS := "+%d"

@onready var _lines: Node = %Lines
@onready var _menu: UiMenu = %Menu


## decides: he can start the next one. The others wait for him, by name.
func show_ending(ending: RunEnding, decides: bool, host_name := "") -> void:
	var delivered := ending.is_delivered()
	(%Title as Label).text = "Delivered" if delivered else "Not delivered"
	for line: RunEnding.Line in ending.lines:
		_say(line.label + "   ", &"QuietText")
		_say(line.value, &"", true)
		_say(POINTS % line.points if line.points > 0 else "", &"GoodText")
	(%Sum as Control).visible = delivered
	(%Rank as Label).text = ending.rank
	(%Total as Label).text = str(ending.total)
	if decides:
		_menu.items = {&"again": "Drive again", &"leave": "Leave"}
	(%Waiting as Label).visible = not decides
	(%Waiting as Label).text = "%s starts the next one." % host_name
	_menu.chosen.connect(func(id: StringName) -> void: (again if id == &"again" else leave).emit())


func _say(words: String, kind: StringName, takes_room := false) -> void:
	var label := Label.new()
	label.text = words
	label.theme_type_variation = kind
	if takes_room:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lines.add_child(label)
