class_name UiPanel
extends PanelContainer
## What a screen's content sits in: a sheet of map paper, taped up a little askew. It is as wide as `width` says, whatever is in it: long words wrap or are cut short.

@export var crooked := true              ## stuck on by hand

enum Width { NARROW, WIDE, MIDDLE }

const WIDTHS: Dictionary[Width, int] = {Width.NARROW: UiLook.PANEL_NARROW, Width.WIDE: UiLook.PANEL_WIDE, Width.MIDDLE: UiLook.PANEL_MIDDLE}

@export var width := Width.NARROW:
	set(value):
		width = value
		custom_minimum_size.x = WIDTHS[width]


func _ready() -> void:
	width = width
	if crooked:
		UiLively.askew(self, -1.0 if (owner.scene_file_path.hash() if owner != null else 0) % 2 else 1.0)
