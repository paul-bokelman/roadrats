class_name SourceFiles
## The project's own files, for the tests that read them. What is skipped is decided here, once.

## sets: places built by hand in code, in a designer's own style (sets/CLAUDE.md). addons: other people's. assets: no code.
const SKIP: Array[String] = ["res://.godot", "res://addons", "res://assets", "res://sets"]

static var _COMMENT := RegEx.create_from_string("(^|\\s)#.*$")
static var _code: Dictionary[String, PackedStringArray] = {}


## Every file under a folder whose name ends in one of these.
static func ending(endings: Array[String], under := "res://") -> PackedStringArray:
	var out := PackedStringArray()
	if under.trim_suffix("/") in SKIP:
		return out
	for sub: String in DirAccess.get_directories_at(under):
		out.append_array(ending(endings, under.path_join(sub)))
	for file: String in DirAccess.get_files_at(under):
		if endings.any(func(end: String) -> bool: return file.ends_with(end)):
			out.append(under.path_join(file))
	return out


static func scripts() -> PackedStringArray:
	return ending([".gd"])


## The scripts the game itself runs, without tests and what only tests use.
static func game_scripts() -> PackedStringArray:
	var out := PackedStringArray()
	for file: String in scripts():
		if not is_test(file):
			out.append(file)
	return out


static func is_test(file: String) -> bool:
	return file.begins_with("res://tests/") or file.contains("/smoke/") or file.get_file().begins_with("test_") \
			or file.ends_with("_suite.gd") or file.ends_with("_test_kit.gd")


## A script's lines without their comments (line numbers stay the same).
static func code(file: String) -> PackedStringArray:
	if not _code.has(file):
		var lines := PackedStringArray()
		for line: String in FileAccess.get_file_as_string(file).split("\n"):
			lines.append(_COMMENT.sub(line, ""))
		_code[file] = lines
	return _code[file]
