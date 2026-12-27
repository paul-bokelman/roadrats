class_name CageStrap
extends Node3D
## One of the straps over the cage. It belongs to what the cage is strapped to and stays there when the cage goes. Tight it runs
## over the roof; undone it lies beside it. Whoever uses it undoes it or does it up (TigerCage.handled: which one).

var cage: TigerCage

var _index := 0
var _tight := true

@onready var _look: Node3D = $Look
@onready var _tight_part: Node3D = _look.find_child("Tight", true, false) as Node3D
@onready var _slack_part: Node3D = _look.find_child("Slack", true, false) as Node3D
@onready var _solid: StaticBody3D = $Solid
@onready var _high: CollisionShape3D = $Solid/High
@onready var _low: CollisionShape3D = $Solid/Low
@onready var _use: Interactable = $Solid/Interactable


static func create(of: TigerCage, index: int) -> CageStrap:
	var made := (load("res://tiger/cage_strap.tscn") as PackedScene).instantiate() as CageStrap
	made.cage = of
	made._index = index
	made.name = "Strap%d" % (index + 1)
	return made


func _ready() -> void:
	top_level = true
	process_physics_priority = Traveller.PRIORITY
	_solid.top_level = true
	_solid.global_transform = Transform3D(Basis.IDENTITY, Deck.origin_of(cage.mount)) * _place()
	_use.seen_at = $Place as Node3D
	_use.used.connect(func(by: Node) -> void: cage.handled.emit(&"strap", by, _index))
	set_tight(true)


func set_tight(on: bool) -> void:
	_tight = on
	_tight_part.visible = on
	_slack_part.visible = not on
	_high.disabled = not on
	_low.disabled = on
	show_use()


func is_tight() -> bool:
	return _tight


func show_use() -> void:
	_use.prompt = "Undo" if _tight else "Tie down"


func _place() -> Transform3D:
	return cage.stands().translated_local(Vector3(0.0, 0.0, cage.numbers.straps_at[_index]))


func _physics_process(_delta: float) -> void:
	global_transform = cage.mount.global_transform * _place()


func _process(_delta: float) -> void:
	_look.global_transform = cage.mount.shown_transform() * _place()
