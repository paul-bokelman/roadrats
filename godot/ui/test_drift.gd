extends TestSuite
## Keeps the interface one thing: only the kit and the theme may decide how anything looks or make their own controls.

const MAY_STYLE: Array[String] = ["res://ui/kit/", "res://ui/theme/"]
## Not allowed anywhere outside the kit and the theme.
const STYLING := "theme_override_|add_theme_\\w+_override|LabelSettings|StyleBox(Flat|Texture|Line|Empty)|SystemFont"
## Not allowed in the rest of ui/ either.
const OWN_LOOK := "\\bColor\\(|\\bColor\\.|Color8\\(|custom_minimum_size|font_size|self_modulate|\\bmodulate = "
const OWN_CONTROLS := "\\b(Button|CheckBox|CheckButton|OptionButton|LineEdit|TextEdit|HSlider|VSlider|SpinBox|ItemList|ColorRect|RichTextLabel)(\\.new\\(|\" parent)"


func test_nothing_styles_itself() -> void:
	_no_file_has(STYLING, "res://", "its own styling: put it in ui/theme")


func test_screens_and_hud_use_only_the_theme() -> void:
	_no_file_has(OWN_LOOK, "res://ui/screens", "its own colour or size: name it in ui_look.gd")
	_no_file_has(OWN_LOOK, "res://ui/hud", "its own colour or size: name it in ui_look.gd")


func test_screens_and_hud_use_only_kit_parts() -> void:
	for folder: String in ["res://ui/screens", "res://ui/hud"]:
		_no_file_has(OWN_CONTROLS, folder, "its own control: use the kit's")


func test_the_lint_itself_works() -> void:
	var expression := RegEx.create_from_string(OWN_CONTROLS)
	check(expression.search("[node name=\"A\" type=\"Button\" parent=\".\"]") != null, "finds a plain button in a scene")
	check(expression.search("var b := UiButton.new()") == null, "allows a kit button")
	check(RegEx.create_from_string(STYLING).search("label.add_theme_color_override(a, b)") != null, "finds an override")


func _no_file_has(pattern: String, folder: String, what: String) -> void:
	var expression := RegEx.create_from_string(pattern)
	for file: String in SourceFiles.ending([".gd", ".tscn", ".tres"], folder):
		if SourceFiles.is_test(file) or MAY_STYLE.any(file.begins_with):
			continue
		var lines := FileAccess.get_file_as_string(file).split("\n")
		for i in lines.size():
			if expression.search(lines[i]):
				check(false, "%s:%d has %s" % [file, i + 1, what])
