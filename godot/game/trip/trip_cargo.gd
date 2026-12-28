class_name TripCargo
extends Node
## The cargo in a run: tells the rules when it has left the rig and when it is back on, and the crew what has happened to it.
## (A bridge: until cargo/ brings Cargo and Statue, the cargo is a plain heavy crate that slides off by itself, and is heaved back
## on from near the trailer by looking at it and pressing use.)

const LOOKS_EVERY := 12              ## steps
const HEAVES_WITHIN := 7.0           ## metres from the trailer

var _place: TripPlace
var _steps := 0
var _aboard := true                  ## host: as of the last look
var _told_off := false
var _heave: Interactable


func setup(place: TripPlace) -> void:
	_place = place
	_heave = place.uses.offer(place.cargo.solid, place.cargo, _on_heave)
	_heave.prompt = "Heave it on"
	place.run.statue_changed.connect(_on_statue)
	_on_statue()


func _physics_process(_delta: float) -> void:
	_steps += 1
	if _place == null or not Net.is_host() or _steps % LOOKS_EVERY != 0 or _place.run.is_over():
		return
	var crate := _place.cargo
	var aboard := crate.ride != null
	if aboard and not _aboard:
		_place.run.statue_loaded()
	elif not aboard and (_aboard or crate.is_resting()):
		_place.run.statue_fell(_place.way.metres(crate.global_position))
	_aboard = aboard


func _on_statue() -> void:
	var off := not _place.run.statue.aboard
	_heave.enabled = off
	if off and not _told_off:
		_place.hud.say("The cargo fell off! Go back and heave it on.")
	_told_off = off


## Host.
func _on_heave(by: Player) -> void:
	var crate := _place.cargo
	if crate.ride != null:
		return
	if _place.trailer.truck == null or crate.global_position.distance_to(_place.trailer.global_position) > HEAVES_WITHIN:
		_place.hud.tell(by, "Bring the trailer nearer.")
		return
	_place.load_cargo()
