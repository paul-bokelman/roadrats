class_name TestSuite
extends Node
## A test file is test_<name>.gd next to the code it tests, and extends this. Every method called test_* is one test,
## run on a fresh copy of the suite inside the scene tree. Run them with tools/test.sh.
## Whatever a test adds to the scene is taken away after it, and what is global is put back (CleanSlate).
## Wait in physics steps, never in real time: tests run as fast as the computer lets them.

var failures := PackedStringArray()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func eq(got: Variant, want: Variant, what: String) -> void:
	if got != want:
		failures.append("%s: got %s, want %s" % [what, got, want])


func near(got: float, want: float, what: String, within := 0.001) -> void:
	if absf(got - want) > within:
		failures.append("%s: got %s, want %s" % [what, got, want])


# --- Waiting ---

## Wait a number of physics steps (120 a second).
func steps(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Wait game time, counted in physics steps so it is the same on any machine.
func seconds(time: float) -> void:
	await steps(ceili(time * Engine.physics_ticks_per_second))


## Waits until it is so. Returns whether it came true in time (game time).
func until(what: Callable, time: float) -> bool:
	for i in ceili(time * 30.0):
		if what.call():
			return true
		await steps(4)
	return what.call()
