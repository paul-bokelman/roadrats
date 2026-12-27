class_name ErrorCatcher
extends Logger
## Collects the errors the engine reports while something runs: OS.add_logger(catcher), then OS.remove_logger(catcher).

var errors := PackedStringArray()
var only_scripts := false          ## not the engine's own, nor push_error()

var _lock := Mutex.new()


func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
		error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING or (only_scripts and error_type != ERROR_TYPE_SCRIPT):
		return
	_lock.lock()
	errors.append("%s (%s:%d)" % [rationale if not rationale.is_empty() else code, file.get_file(), line])
	_lock.unlock()
