class_name Cargo
extends Node
## The statue in a run: add one beside it on every machine, call setup(), and place_roped() where the run begins. On the host
## what happens to it goes to the rules (Run); everybody can ask what is left of it and what lies on the rig.

const LOOKS_EVERY := 12             ## steps

var run: Run                        ## null: nobody keeps count (a yard, a film)
var statue: Statue
var mount: Ride                     ## what it is roped to: the trailer
var aboard := true                  ## host: it is on something of the rig
var ropes := 0                      ## host: how many hold it

var _steps := 0
var _metres := Callable()
var _along: Array[StringName] = []  ## host: the loose pieces on the rig, as the rules last heard


## metres: where a place in the world is along the route (for where it lies once it has fallen off); left out: where the truck is.
func setup(the_run: Run, the_statue: Statue, onto: Ride, metres := Callable()) -> void:
	run = the_run
	statue = the_statue
	mount = onto
	_metres = metres
	statue.mount = onto
	if not Net.is_host():
		return
	statue.broke.connect(_on_broke)
	statue.lost.connect(_on_lost)


## Every machine: in its place on its mount, with so many ropes over it.
func place_roped(with := 2) -> void:
	statue.put_on(mount, statue.place_on(mount))        # (on the others until they hear where it really is)
	var lashing := Lashing.give(statue, mount, with, statue.lash_points)
	if Net.is_host():
		lashing.changed.connect(_on_ropes_changed)
		_on_ropes_changed()


## Which pieces that have come off lie on the truck or the trailer now, or are in the hands of somebody who rides.
func pieces_on_rig() -> Array[StringName]:
	var out: Array[StringName] = []
	for thing: Thing in Thing.all:
		if thing.kind in Statue.PIECES and thing.ride != null and thing.kind not in out:
			out.append(thing.kind)
	return out


# --- The host --------------------------------------------------------------------------------------------------------------

func _on_ropes_changed() -> void:
	ropes = Lashing.of(statue).count()
	if run != null:
		run.statue_roped(ropes)


func _on_broke(piece: StringName) -> void:
	if run != null:
		run.statue_broke(piece)


func _on_lost() -> void:
	aboard = false
	if run != null:
		run.statue_lost()


## Host: something fell where nobody comes. The place joins its drops to this: drop.body_entered.connect(cargo.fell_in).
func fell_in(body: Node3D) -> void:
	if body == statue.solid:
		statue.fall_for_good()


## Whether it is still on something of the rig.
func _physics_process(_delta: float) -> void:
	_steps += 1
	if statue == null or _steps % LOOKS_EVERY != 0 or not Net.is_host() or statue.is_lost:
		return
	var on_rig := statue.ride != null and not statue.is_heaved()      # (on its way up it is not on yet: nobody ties it or drives off)
	var was := aboard
	aboard = on_rig
	if run == null:
		return
	if on_rig and not was:
		run.statue_loaded()
		run.statue_roped(ropes)
	elif not on_rig and (was or statue.is_resting()):
		run.statue_fell(_metres.call(statue.global_position) as float if _metres.is_valid() else -1.0)
	var along := pieces_on_rig()
	if along != _along:
		_along = along
		run.statue_carries(along)
