class_name RunStatue
## The statue as the rules know it: its ropes, whether it stands on the rig, which pieces have snapped off and which of those ride
## along. Read it freely; only Run changes it.

var roped: int                              ## ropes that hold it down
var aboard := true                          ## on the rig; false: it lies where it fell
var at := 0.0                               ## metres along the route where it lies, when it isn't aboard
var pieces_off: Array[StringName] = []      ## snapped off
var pieces_along: Array[StringName] = []    ## of those: loose on the rig, so the buyer gets them
var lost := false                           ## gone for good

var _tuning: RunTuning


func _init(tuning: RunTuning) -> void:
	_tuning = tuning
	roped = tuning.ropes


## Whether nothing holds it.
func is_loose() -> bool:
	return aboard and roped == 0


# --- Called by Run ---

func rope(count: int) -> bool:
	var to := clampi(count, 0, _tuning.ropes_most)
	if not aboard or lost or to == roped:
		return false
	roped = to
	return true


## Off the rig, or dragged along while it is: metres is where it lies now.
func fall(metres: float) -> bool:
	if lost or (not aboard and absf(metres - at) <= 1.0):
		return false
	aboard = false
	roped = 0
	at = metres
	return true


func load_up() -> bool:
	if aboard or lost:
		return false
	aboard = true
	return true


func snap(piece: StringName) -> bool:
	if lost or piece not in _tuning.statue_pieces or piece in pieces_off:
		return false
	pieces_off.append(piece)
	return true


## Which of the pieces that are off ride on the rig now.
func carry(pieces: Array[StringName]) -> bool:
	var along: Array[StringName] = []
	for piece: StringName in pieces_off:
		if piece in pieces:
			along.append(piece)
	if lost or along == pieces_along:
		return false
	pieces_along = along
	return true


func lose() -> bool:
	if lost:
		return false
	lost = true
	aboard = false
	roped = 0
	return true


func to_data() -> Dictionary:
	return {"roped": roped, "aboard": aboard, "at": at, "off": pieces_off.map(func(piece: StringName) -> String: return String(piece)),
			"along": pieces_along.map(func(piece: StringName) -> String: return String(piece)), "lost": lost}


## null if the data is no good.
static func from_data(data: Variant, tuning: RunTuning) -> RunStatue:
	var reader := PlainReader.new(data)
	var statue := RunStatue.new(tuning)
	statue.roped = reader.whole("roped", 0, tuning.ropes_most)
	statue.aboard = reader.flag("aboard")
	statue.at = reader.number("at")
	for piece: StringName in reader.ids("off"):
		reader.ok = reader.ok and statue.snap(piece)
	var along := reader.ids("along")
	statue.carry(along)
	reader.ok = reader.ok and statue.pieces_along.size() == along.size()
	statue.lost = reader.flag("lost")
	return statue if reader.ok else null
