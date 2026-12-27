extends SceneTree
## Saves the themes after a change to ui_look.gd or sign_painter.tres:
## tools/godot.sh --headless --path godot --script res://ui/theme/save_theme.gd


func _init() -> void:
	var error := UiThemeMaker.save()
	print("saved the themes" if error == OK else "could not save them: %s" % error_string(error))
	quit(0 if error == OK else 1)
