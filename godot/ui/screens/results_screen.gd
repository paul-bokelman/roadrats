class_name ResultsScreen
extends UiScreen
## How the run ended: five lines and what each was worth, the sum and what that makes of you. The group photo lies beside it.

signal line_came(last: bool)          ## one more is there to read; last: the sum, or how it was lost
signal again
signal leave

const POINTS := "+%d"
const FIRST := 0.4                    ## seconds until the first line
const EVERY := 0.25

var _rows: Array[Array] = []

@onready var _lines: Node = %Lines
@onready var _menu: UiMenu = %Menu


## decides: he can start the next one. The others wait for him, by name.
func show_ending(ending: RunEnding, decides: bool, host_name := "") -> void:
	var delivered := ending.is_delivered()
	(%Title as Label).text = title_of(ending)
	for line: RunEnding.Line in ending.lines.slice(0 if delivered else 1):      # (the title says what was lost)
		_rows.append([_say(line.label + "   ", &"QuietText"), _say(line.value, &"", true),
				_say(POINTS % line.points if line.points > 0 else "", &"GoodText")])
	if delivered:
		_rows.append([%Sum as Control])
	_tell_lines()
	(%Sum as Control).visible = delivered
	(%Rank as Label).text = ending.rank
	(%Total as Label).text = str(ending.total)
	if decides:
		_menu.items = {&"again": "Drive again", &"leave": "Leave"}
	(%Waiting as Label).visible = not decides
	(%Waiting as Label).text = "%s starts the next one." % host_name
	_menu.chosen.connect(func(id: StringName) -> void: (again if id == &"again" else leave).emit())


## What happened, in a few words: the photo says it too when there is no rank.
static func title_of(ending: RunEnding) -> String:
	match ending.loss:
		RunEnding.Loss.NONE: return "Delivered"
		RunEnding.Loss.STATUE_LOST: return "Lost the statue"
		RunEnding.Loss.NIGHT: return "The buyer has left"
	return "Lost the truck"


func arriving() -> Array[Control]:
	return super().filter(func(part: Control) -> bool: return part != %Sum)


func _tell_lines() -> void:
	for row: Array in _rows:
		UiLively.hold_back(Array(row, TYPE_OBJECT, &"Control", null))
	await get_tree().create_timer(FIRST, true, true).timeout
	for i in _rows.size():
		UiLively.arrive(Array(_rows[i], TYPE_OBJECT, &"Control", null))
		line_came.emit(i == _rows.size() - 1)
		await get_tree().create_timer(EVERY, true, true).timeout


func _say(words: String, kind: StringName, takes_room := false) -> Label:
	var label := Label.new()
	label.text = words
	label.theme_type_variation = kind
	if takes_room:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lines.add_child(label)
	return label
