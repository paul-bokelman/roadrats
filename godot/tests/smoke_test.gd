class_name SmokeTest
extends Node
## What the smoke tests share (tools/net_smoke.sh): real copies of the game that play together in real time. Each says what
## it is on its command line, checks what it sees and ends with PASSED or FAILED.

const WAIT := 20.0                  ## seconds for any one step
const FIRST_WAIT := 90.0            ## another copy may have to wait its turn to start

const PICTURE_AFTER := 0.4         ## seconds after a step, so that what it led to has been drawn

var failed := false
var _pictures := option("pictures")  ## a folder: a picture of what this copy shows after every step (not when headless)
var _taken := 0


## "" if it wasn't given.
static func option(called: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called):
			return arg.get_slice("=", 1)
	return ""


func check(ok: bool, what: String) -> void:
	print("[smoke] %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok and not failed:           # (what follows would only trip over it)
		failed = true
		print("[smoke]       so far: %s\n[smoke] FAILED" % so_far())
		get_tree().quit(1)
	if ok and _pictures != "":
		_taken += 1
		_picture("%s_%02d_%s" % [option("role"), _taken, what.validate_filename().replace(" ", "_").left(48)])


func _picture(called: String) -> void:
	await pause(PICTURE_AFTER)
	get_viewport().get_texture().get_image().save_png(_pictures.path_join(called + ".png"))


## What helps to understand a failure.
func so_far() -> String:
	return "nothing noted"


## After a failure it never comes back: the game is quitting, and what the script holds on to is going with it.
func until(done: Callable, at_most := WAIT) -> bool:
	if failed:
		await pause(3600.0)
	var end := Time.get_ticks_msec() + at_most * 1000.0
	while not done.call():
		if Time.get_ticks_msec() > end or failed:
			return false
		await get_tree().process_frame
	return true


func pause(time: float) -> void:
	await get_tree().create_timer(time).timeout


## leave: how this copy goes away again.
func finish(leave: Callable) -> void:
	print("[smoke] %s" % ("FAILED" if failed else "PASSED"))
	leave.call()
	await pause(0.2)
	get_tree().quit(1 if failed else 0)
