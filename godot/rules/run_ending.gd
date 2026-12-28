class_name RunEnding
## How a run ended, for the end screen: lines to read, and for a delivery what the buyer pays for each, a total and a rank.

enum Loss { NONE, STATUE_LOST, NIGHT, TRUCK_IN_RAVINE }

## Worst first. The dollars each takes: RunTuning.ranks.
const RANKS: Array[String] = ["Lose our number", "Technically a delivery", "Some guys with a truck", "Suspiciously competent", "Actual smugglers"]
const PIECES: Dictionary[StringName, String] = {      ## what the buyer calls them
	&"statue_arm_point": "Pointing arm", &"statue_arm_hip": "Other arm", &"statue_head": "Head",
}
const LOST: Dictionary[Loss, Array] = {   ## what, how
	Loss.STATUE_LOST: ["The statue", "Gone for good"],
	Loss.NIGHT: ["The buyer", "He left at nightfall"],
	Loss.TRUCK_IN_RAVINE: ["The truck", "Into the ravine"],
}


class Line:
	var label: String
	var value: String
	var dollars: int


	func _init(the_label: String, the_value: String, the_dollars := 0) -> void:
		label = the_label
		value = the_value
		dollars = the_dollars


var loss := Loss.NONE         ## NONE: delivered
var lines: Array[Line] = []
var total := 0
var rank := ""                ## empty after a failed run
var metres := 0.0
var seconds := 0.0            ## since setting off


## The buyer pays for the statue as it arrives: its body, each piece still on, half for one brought along loose, and for the
## daylight that is left. What is left of the wad counts with it.
static func delivered(run: Run, tuning: RunTuning) -> RunEnding:
	var ending := _make(run)
	var statue := run.statue
	ending._add("The statue", "Delivered", tuning.pay_body)
	for piece: StringName in tuning.statue_pieces:
		var title := PIECES.get(piece, String(piece).capitalize()) as String
		if piece not in statue.pieces_off:
			ending._add(title, "Still on", tuning.pay_piece)
		elif piece in statue.pieces_along:
			ending._add(title, "Brought along", roundi(tuning.pay_piece * 0.5))
		else:
			ending._add(title, "Left in the desert")
	var left := 1.0 - run.day()
	ending._add("Daylight", "%s to spare" % clock(left * tuning.day_seconds), roundi(tuning.pay_daylight * left))
	ending._add("The wad", "$%d" % run.cash, run.cash)
	for i in tuning.ranks.size():
		if ending.total >= tuning.ranks[i]:
			ending.rank = RANKS[i]
	return ending


static func failed(run: Run, how: Loss, tuning: RunTuning) -> RunEnding:
	var ending := _make(run)
	ending.loss = how
	ending._add("Lost", LOST[how][0] as String)
	ending._add("How", LOST[how][1] as String)
	var where := run.statue.at if how == Loss.STATUE_LOST and not run.statue.aboard else run.truck.metres      # (where it went, not where the truck stood)
	ending._add("Where", run.route.describe(where, tuning.event_near))
	ending._add("After", clock(ending.seconds))
	return ending


## 754 -> "12:34"
static func clock(time: float) -> String:
	return "%d:%02d" % [floori(time / 60.0), floori(time) % 60]


func is_delivered() -> bool:
	return loss == Loss.NONE


static func _make(run: Run) -> RunEnding:
	var ending := RunEnding.new()
	ending.metres = run.truck.metres
	ending.seconds = run.road_seconds()
	return ending


func _add(label: String, value: String, dollars := 0) -> void:
	lines.append(Line.new(label, value, dollars))
	total += dollars


func to_data() -> Dictionary:
	var said: Array[Dictionary] = []
	for line: Line in lines:
		said.append({"label": line.label, "value": line.value, "dollars": line.dollars})
	return {"loss": loss, "lines": said, "total": total, "rank": rank, "metres": metres, "seconds": seconds}


## null if the data is no good.
static func from_data(data: Variant) -> RunEnding:
	var reader := PlainReader.new(data)
	var ending := RunEnding.new()
	ending.loss = reader.whole("loss", 0, Loss.size() - 1) as Loss
	for each: Variant in reader.list("lines"):
		var line := PlainReader.new(each)
		ending._add(line.text("label"), line.text("value"), line.amount("dollars"))
		reader.ok = reader.ok and line.ok
	ending.rank = reader.text("rank")
	ending.metres = reader.number("metres")
	ending.seconds = reader.number("seconds")
	return ending if reader.ok and ending.total == reader.amount("total") else null
