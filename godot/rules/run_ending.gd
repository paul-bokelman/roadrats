class_name RunEnding
## How a run ended, for the end screen: lines to read, and for a delivery points, a total and a rank.

enum Loss { NONE, TIGER_IN_RAVINE, TIGER_LEFT, TRUCK_WRECKED, TRUCK_IN_RAVINE, STATUE_LOST, NIGHT }

## Worst first. The points each takes: RunTuning.ranks.
const RANKS: Array[String] = ["Lose our number", "Technically a delivery", "Some guys with a truck", "Suspiciously competent", "Actual smugglers"]
const MOODS: Dictionary[RunTiger.Mood, String] = {
	RunTiger.Mood.CALM: "Fed and calm", RunTiger.Mood.RESTLESS: "Peckish",
	RunTiger.Mood.ANGRY: "Furious", RunTiger.Mood.OUT: "Driving, apparently",
}
const LOST: Dictionary[Loss, Array] = {   ## what, how
	Loss.TIGER_IN_RAVINE: ["The tiger", "Into the ravine"],
	Loss.TIGER_LEFT: ["The tiger", "Nobody went back for it"],
	Loss.TRUCK_WRECKED: ["The truck", "Driven to pieces"],
	Loss.TRUCK_IN_RAVINE: ["The truck", "Into the ravine"],
	Loss.STATUE_LOST: ["The statue", "Gone for good"],
	Loss.NIGHT: ["The buyer", "He left at nightfall"],
}


class Line:
	var label: String
	var value: String
	var points: int

	func _init(the_label: String, the_value: String, the_points := 0) -> void:
		label = the_label
		value = the_value
		points = the_points


var loss := Loss.NONE         ## NONE: delivered
var lines: Array[Line] = []
var total := 0
var rank := ""                ## empty after a failed run
var metres := 0.0
var seconds := 0.0            ## since setting off


static func delivered(run: Run, tuning: RunTuning) -> RunEnding:
	var ending := _make(run)
	var crew := run.crew.filter(func(each: RunPerson) -> bool: return each.here)
	var alive := crew.filter(func(each: RunPerson) -> bool: return each.is_alive() and not each.is_left).size()
	var mood := run.tiger.mood()
	ending._add("The tiger", MOODS[mood], tuning.points_mood[mood])
	var whole := 1.0 - run.tiger.damage
	if run.tiger.cage == RunTiger.Cage.GONE:
		ending._add("The cage", "What cage?")
	elif mood == RunTiger.Mood.OUT:
		ending._add("The cage", "Empty")
	else:
		ending._add("The cage", "Like new" if whole >= 1.0 else "%d%% of a cage" % roundi(whole * 100.0), roundi(tuning.points_cage * whole))
	ending._add("The crew", "%d of %d made it" % [alive, crew.size()], roundi(float(tuning.points_crew * alive) / maxi(crew.size(), 1)))
	ending._add("The truck", "%d%% of it left" % roundi((1.0 - run.truck.damage) * 100.0), roundi(tuning.points_truck * (1.0 - run.truck.damage)))
	var early := clampf(inverse_lerp(tuning.slow_seconds, tuning.fast_seconds, ending.seconds), 0.0, 1.0)
	ending._add("The time", clock(ending.seconds), roundi(tuning.points_time * early))
	for i in tuning.ranks.size():
		if ending.total >= tuning.ranks[i]:
			ending.rank = RANKS[i]
	return ending


static func failed(run: Run, how: Loss, tuning: RunTuning) -> RunEnding:
	var ending := _make(run)
	ending.loss = how
	ending._add("Lost", LOST[how][0] as String)
	ending._add("How", LOST[how][1] as String)
	ending._add("Where", run.route.describe(run.truck.metres, tuning.event_near))
	ending._add("After", clock(ending.seconds))
	var tiger_lost := how == Loss.TIGER_IN_RAVINE or how == Loss.TIGER_LEFT
	ending._add("Left", "%d%% of a truck" % roundi((1.0 - run.truck.damage) * 100.0) if tiger_lost else "A tiger, no truck")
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


func _add(label: String, value: String, points := 0) -> void:
	lines.append(Line.new(label, value, points))
	total += points


func to_data() -> Dictionary:
	var said: Array[Dictionary] = []
	for line: Line in lines:
		said.append({"label": line.label, "value": line.value, "points": line.points})
	return {"loss": loss, "lines": said, "total": total, "rank": rank, "metres": metres, "seconds": seconds}


## null if the data is no good.
static func from_data(data: Variant) -> RunEnding:
	var reader := PlainReader.new(data)
	var ending := RunEnding.new()
	ending.loss = reader.whole("loss", 0, Loss.size() - 1) as Loss
	for each: Variant in reader.list("lines"):
		var line := PlainReader.new(each)
		ending._add(line.text("label"), line.text("value"), line.amount("points"))
		reader.ok = reader.ok and line.ok
	ending.rank = reader.text("rank")
	ending.metres = reader.number("metres")
	ending.seconds = reader.number("seconds")
	return ending if reader.ok and ending.total == reader.amount("total") else null
