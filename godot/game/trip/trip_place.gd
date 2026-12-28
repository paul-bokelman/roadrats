class_name TripPlace
extends Node3D
## One run as a place: the desert of its seed, the stops on it, the rig and its cargo, the crew, the rules (TripLink) and what makes
## each rule real (the other nodes). Every machine builds the same from the seed; what has happened since comes from the host.
## The rig is these three scenes: the real ones go here.

const TRUCK := "res://truck/truck.tscn"
const TRAILER := "res://truck/trailer.tscn"
const CARGO := "res://truck/heavy_box.tscn"        ## (A bridge: a plain heavy crate, until cargo/ brings the statue)
const CARGO_STANDS := Vector3(0.0, 0.02, -0.8)     ## on the trailer, from the middle of its deck

var the_seed := 1                    ## set it before the place enters the tree
var tuning := TripTuning.standard()
var way: TripWay
var stops: Array[Stop] = []          ## as the rules count them
var truck: Truck
var trailer: Trailer
var cargo: LooseThing
var players: Players
var run: Run:
	get: return link.run

@onready var desert: Desert = $Desert
@onready var link: TripLink = $Link
@onready var uses: TripUses = $Uses
@onready var things: Things = $Things
@onready var engine: TripEngine = $Engine
@onready var hood: TripHood = $Hood
@onready var shops: TripShops = $Shops
@onready var people: TripPeople = $People
@onready var load_: TripCargo = $Load
@onready var ending: TripEnding = $Ending
@onready var hud: TripHud = $Hud
@onready var music: TripMusic = $Music


func _ready() -> void:
	desert.build(the_seed)
	way = TripWay.new(desert.road)
	_stand_the_stops()
	_park_the_rig()
	_bring_the_crew()
	link.setup(self)
	uses.setup(self)
	engine.setup(self)
	hood.setup(self)
	shops.setup(self)
	people.setup(self)
	load_.setup(self)
	ending.setup(self)
	hud.setup(self)
	if Net.is_host():
		TripStart.load_up(truck, things)
	App.run = run
	TripJoins.join(self)


func _exit_tree() -> void:
	App.run = null


## The player a person of the rules is, or null: he isn't here now.
func player_of(who: String) -> Player:
	for each: NetPlayer in Net.crew():
		if who_is(each) == who:
			return players.of_id.get(each.id)
	return null


## What the rules call somebody: his slot, which is kept for him when he comes back.
static func who_is(member: NetPlayer) -> String:
	return str(member.slot)


func person(player: Player) -> RunPerson:
	return run.person(str(player.slot)) if player != null else null


## Host: the whole rig stands on the road there, by the route's metres. For tests and scripts.
func put_rig(along: float) -> void:
	var there := way.spot(along)
	desert.prepare_solid(there.origin)
	truck.put_at(Transform3D(Basis.looking_at(Vector3(there.basis.z.x, 0.0, there.basis.z.z)), there.origin + Vector3.UP * 0.15))
	if trailer.truck != null:
		trailer.put_behind(truck)


## Host: the cargo stands in its place on the trailer again. For tests and films.
func load_cargo() -> void:
	cargo.put_on(trailer, Transform3D(Basis.IDENTITY, CARGO_STANDS + Vector3(0.0, trailer.deck_height, 0.0)))


func _stand_the_stops() -> void:
	for slot: RoadSlot in way.road.stops:
		var stop := TripWay.def_of(slot).scene.instantiate() as Stop
		stop.name = String(slot.id)
		stop.transform = slot.place
		add_child(stop)
		stops.append(stop)


func _park_the_rig() -> void:
	truck = (load(TRUCK) as PackedScene).instantiate() as Truck
	trailer = (load(TRAILER) as PackedScene).instantiate() as Trailer
	cargo = (load(CARGO) as PackedScene).instantiate() as LooseThing
	truck.name = "Truck"
	trailer.name = "Trailer"
	cargo.name = "Cargo"
	add_child(truck)
	add_child(trailer)
	add_child(cargo)
	truck.put_at(stops[0].parked(RigWay.nose_of(truck)).translated_local(Vector3.UP * 0.05))
	truck.handbrake_on = true
	trailer.put_behind(truck)
	load_cargo()
	for thing: Node3D in [truck, trailer, cargo]:
		desert.follow(thing)


func _bring_the_crew() -> void:
	players = Players.new()
	players.name = "Players"
	for spot: StopSpot in stops[0].spots(StopSpot.CREW):
		var mark := Marker3D.new()
		mark.transform = spot.global_transform
		players.add_child(mark)
	players.child_entered_tree.connect(func(child: Node) -> void:
		if child is Player:
			_welcome.call_deferred(child as Player))
	add_child(players)
	Hands.give_all(players)


func _welcome(player: Player) -> void:
	if not is_instance_valid(player):
		return
	desert.follow(player)
	if player.local != null:
		player.local.view.far = Desert.SIGHT
