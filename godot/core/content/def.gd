class_name Def
extends Resource
## One piece of content: a character, a stop, a road event...
## Each is one .tres file named after its id, in its kind's folder (Content.KINDS). Subclass per kind.

@export var id: StringName          ## same as the file name
@export var title: String           ## the name players read
