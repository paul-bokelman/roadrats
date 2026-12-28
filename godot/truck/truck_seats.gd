class_name TruckSeats
extends Node3D
## Who sits where in the cab. The host decides, every machine knows. Whoever takes the wheel gets the truck: from then on
## his machine moves it (Truck). When he gets out, the host does.

const ROLLS := 1.5                   ## metres a second: got out of slower than this, it is left with the handbrake on

var _truck: Truck
var _seats: Array[Seat] = []


func setup(truck: Truck) -> void:
	_truck = truck
	for child: Node in get_children():
		var seat := child as Seat
		_seats.append(seat)
		seat.door.used.connect(func(by: Node) -> void: _on_used(seat, by as Player))
	Net.player_ready.connect(_tell_newcomer)
	Net.player_left.connect(_on_player_left)
	set_physics_process(false)
	truck.parts.lost.connect(func(_id: StringName) -> void: _mind_the_doors())
	truck.parts.fitted.connect(func(_id: StringName) -> void: _mind_the_doors())


## Only the host, and only while a door is gone, looks whether a bend takes somebody out of the cab.
func _mind_the_doors() -> void:
	set_physics_process(Net.is_host() and _seats.any(func(seat: Seat) -> bool: return not _truck.parts.is_on(seat.beside)))


func _physics_process(delta: float) -> void:
	for i in _seats.size():
		var seat := _seats[i]
		var out := _truck.felt.x * signf(seat.position.x) > _truck.tuning.falls_out_from
		seat.slides = seat.slides + delta if out and is_instance_valid(seat.sitter) and not _truck.parts.is_on(seat.beside) else 0.0
		if seat.slides > _truck.tuning.falls_out_after:
			seat.slides = 0.0
			Net.tell_all(self, &"get_out", [i])


func driver() -> Player:
	return _in(true)


func passenger() -> Player:
	return _in(false)


func _in(driving: bool) -> Player:
	for seat: Seat in _seats:
		if seat.drives == driving and is_instance_valid(seat.sitter):
			return seat.sitter
	return null


## The truck's controls, as those in the cab hold them. The passenger's hand on the wheel wins.
func fill_in(controls: TruckControls) -> void:
	var at_wheel := driver()
	var beside := passenger()
	if at_wheel != null:
		controls.go = at_wheel.controls.go
		controls.steer = at_wheel.controls.steer
		controls.handbrake = at_wheel.controls.handbrake
		controls.horn = _honks(at_wheel)
	if beside != null:
		controls.handbrake = controls.handbrake or beside.controls.handbrake
		if beside.controls.holds_wheel:
			controls.steer = beside.controls.steer


## The punch button, with nothing in his hand that it would work on. (Only his own machine knows.)
func _honks(who: Player) -> bool:
	var hands := Hands.of(who)
	return who.local != null and who.local.intent.punch_held and who.can_act() and (hands == null or hands.is_empty())


# --- The host decides --------------------------------------------------------------------------------------------------

func _on_used(seat: Seat, by: Player) -> void:
	if by != null and by.seat == null and not is_instance_valid(seat.sitter):
		Net.tell_all(self, &"sit", [_seats.find(seat), by])


## Somebody wants out of his seat.
func ask_get_out() -> void:
	for seat: Seat in _seats:
		if is_instance_valid(seat.sitter) and seat.sitter.authority == Net.asking:
			Net.tell_all(self, &"get_out", [_seats.find(seat)])


## Host: whatever happened to him, he sits there no longer.
func empty(who: Player) -> void:
	for i in _seats.size():
		if _seats[i].sitter == who:
			Net.tell_all(self, &"get_out", [i])


func _on_player_left(who: NetPlayer) -> void:
	for seat: Seat in _seats:
		if Net.is_host() and is_instance_valid(seat.sitter) and seat.sitter.authority == who.id:
			Net.tell_all(self, &"get_out", [_seats.find(seat)])


func _tell_newcomer(id: int) -> void:
	for i in _seats.size():
		if is_instance_valid(_seats[i].sitter):
			Net.tell(id, self, &"sit", [i, _seats[i].sitter])


# --- On every machine ------------------------------------------------------------------------------------------------------

func sit(number: int, who: Player) -> void:
	if who == null:
		return                                   # (he left at that very moment)
	var seat := _seats[number]
	seat.sitter = who
	who.sit_down(_truck, seat)
	if who.is_mine:
		who.pitch = -deg_to_rad(seat.looks_down)
	if seat.drives:
		_truck.handbrake_on = false
		_truck.hand_to(who.authority)


func get_out(number: int) -> void:
	var seat := _seats[number]
	var who := seat.sitter
	seat.sitter = null
	if is_instance_valid(who):
		who.stand_up()
	if seat.drives:
		_truck.handbrake_on = absf(_truck.forward_speed()) < ROLLS and _truck.engine_on      # (or nobody could push it)
		_truck.hand_to(Net.HOST)
