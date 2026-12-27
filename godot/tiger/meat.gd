class_name Meat
extends LooseThing
## A piece of meat, for the tiger. A stand-in: hands and carrying come from the player.

static var all: Array[Meat] = []


static func create(called: String) -> Meat:
	var made := (load("res://tiger/meat.tscn") as PackedScene).instantiate() as Meat
	made.name = called
	return made


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)
