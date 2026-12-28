extends TrackSuite
## Ropes over a heavy box on the trailer: they hold it, jolts work them loose, hands undo, tighten and tie them.

var box: LooseThing
var lashing: Lashing


func _tows() -> bool:
	return true


func _rope(count: int) -> void:
	box = track.box
	lashing = Lashing.give(box, trailer, count)


func _tied() -> Array[int]:
	var out: Array[int] = []
	for i in lashing.room():
		if lashing.looseness(i) != Lashing.NONE:
			out.append(i)
	return out


## How far the box is from where it stood after the rig has braked as hard as it can from 18 m/s.
func _hard_stop() -> float:
	var stood := box.in_frame().origin
	track.place(1300.0, 18.0)
	var driver := track.drive(1300.0)
	driver.top = 18.0
	await seconds(1.0)
	driver.stop_at = driver.gone
	var most := 0.0
	for i in 120 * 5:
		await steps(1)
		most = maxf(most, box.in_frame().origin.distance_to(stood))
	return most


func test_roped_it_stays_through_a_stop_that_shifts_a_loose_one() -> void:
	_rope(2)
	eq(lashing.count(), 2, "two ropes from the start")
	check(box.solid.freeze, "it is held")
	var roped := await _hard_stop()
	near(roped, 0.0, "roped tight it doesn't move", 0.001)
	eq(lashing.count(), 2, "and one stop doesn't undo a rope")
	lashing.undo(0)
	lashing.undo(1)
	check(not lashing.holds() and not box.solid.freeze, "both off: it is loose")
	var loose := await _hard_stop()
	print("    a hard stop from 18 m/s: roped %.4f m, loose %.2f m" % [roped, loose])
	check(loose > 0.2, "the same stop shifts a loose one: %.2f m" % loose)


func test_jolts_work_a_rope_loose_until_it_lets_go() -> void:
	_rope(2)
	var heard := {"worked": 0, "gone": 0, "knocks": 0, "by": me}
	lashing.worked.connect(func(_rope_number: int, _much: float) -> void: heard["worked"] += 1)
	lashing.let_go.connect(func(_rope_number: int, by: Node) -> void:
		heard["gone"] += 1
		heard["by"] = by)
	lashing.knocked.connect(func(_strength: float) -> void: heard["knocks"] += 1)
	lashing.jolt(0.5)
	var loose: Array[float] = [lashing.looseness(0), lashing.looseness(1)]
	check(loose.min() > 0.0 and loose.max() < 1.0 and loose[0] != loose[1], "both are looser, one more than the other: %s" % [loose])
	eq(heard["worked"], 2, "and that is heard")
	near(lashing.gives(), 0.5, "the load has half its slack", 0.01)
	var shifted := await _hard_stop()
	var most := Lashing.TUNING.slack.y * lashing.gives()
	print("    half loose, a hard stop shifts it %.3f m of %.3f; %d knocks; it leans %.1f degrees at most" % [shifted, most, heard["knocks"], Lashing.TUNING.leans * lashing.gives()])
	check(shifted > 0.02 and shifted < most + 0.02, "it shifts as far as the ropes give: %.3f m" % shifted)
	check(heard["knocks"] > 0, "and knocks at the end of it")
	check(box.ride == trailer and box.solid.freeze, "and stays")
	lashing.jolt(1.0)
	eq(lashing.count(), 0, "shaken hard enough, both let go")
	eq(heard["gone"], 2, "which is heard")
	check(heard["by"] == null, "nobody undid them")
	check(not box.solid.freeze, "and the load is loose")


func test_the_road_works_them_loose_only_where_it_is_rough() -> void:
	_rope(2)
	track.place(100.0, 20.0)
	track.drive(100.0).top = 20.0
	await seconds(15.0)
	eq(lashing.looseness(0) + lashing.looseness(1), 0.0, "fifteen seconds of smooth road: as tight as before")
	near(box.in_frame().origin.distance_to(lashing.home.origin), 0.0, "and it hasn't moved", 0.0001)
	track.place(1355.0, 22.0)
	track.driver.along = 1355.0
	var most := 0.0
	for i in 120 * 4:
		await steps(1)
		most = maxf(most, trailer.felt.length())
	print("    over the bumps at 22 m/s the trailer jerks %.1f m/s2 at most; the ropes are %.2f and %.2f loose after it" % [most, lashing.looseness(0), lashing.looseness(1)])


func test_hands_undo_tighten_and_tie() -> void:
	var things := Things.new()
	things.name = "Things"
	add_child(things)
	_rope(0)
	await seconds(0.5)
	check(lashing.can_tie(), "a box that stands still on the deck can be tied")
	check(lashing.tie(me), "so he ties it")
	eq(_tied().size(), 1, "one rope")
	check(box.solid.freeze, "which holds it")
	var use := lashing.get_node("Rope%d/Solid/Interactable" % (_tied()[0] + 1)) as Interactable
	eq(use.prompt, "Undo", "tight, it can be undone")
	lashing.jolt(0.4)
	eq(use.prompt, "Tighten", "loose, it can be pulled tight")
	use.use(me)
	eq(lashing.looseness(_tied()[0]), 0.0, "and is")
	use.use(me)
	eq(lashing.count(), 0, "used again, it is off")
	check(not box.solid.freeze, "and the box loose")
	var ropes := Thing.all.filter(func(thing: Thing) -> bool: return thing.kind == Lashing.ROPE)
	eq(ropes.size(), 1, "the rope lies there")
	check(ropes.size() == 1 and (ropes[0] as Thing).ride == trailer, "on the deck")
	check(lashing.tie(me) and lashing.tie(me), "two go over it")
	check(not lashing.can_tie() and not lashing.tie(me), "and no third: every pair of anchors is taken")
	eq(lashing.room(), 2, "the trailer has two pairs")
