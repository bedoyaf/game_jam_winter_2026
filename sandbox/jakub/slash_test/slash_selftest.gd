extends Node
## The basement's [slash] bubble: the box hides, the screen flashes red (clicks ignored), then the
## next bubble shows. Also checks the real monologue still validates and meeting 1 has the slash.
## Run: godot --headless --path . res://sandbox/jakub/slash_test/slash_selftest.tscn
## Windowed with `-- --shot=<file.png>` it saves a screenshot mid-flash.

const BASEMENT := preload("res://scenes/basement/basement.tscn")
const MONOLOGUE := preload("res://content/cellar/shoggoth_monologue.tres")

var _fails := 0


func _ready() -> void:
	var shot := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot = arg.substr(7)
	_check("the monologue validates (slash is a known tag)", MONOLOGUE.validate().is_empty())
	var before: PackedStringArray = MONOLOGUE.meetings[0].before
	var i := before.find("[slash]")
	_check("meeting 1: [slash] between 'A PIECE OF ME.' and 'NOW INSIDE YOU.'",
			i > 0 and before[i - 1] == "... A PIECE OF ME." and before[i + 1] == "NOW INSIDE YOU.")

	var b := BASEMENT.instantiate()
	add_child(b)
	await _wait(1.0)
	b._play_lines(PackedStringArray(["... A PIECE OF ME.", "[slash]", "NOW INSIDE YOU."]), false)
	b._advance_dialog()  # finish typing
	b._advance_dialog()  # -> the slash
	await _wait(0.2)
	_check("the slash hides the box and flashes red", not b._panel.visible and b._red.visible and b._red.color.a > 0.5)
	if shot != "":
		get_viewport().get_texture().get_image().save_png(shot)
	b._advance_dialog()  # a click mid-slash does nothing
	_check("clicks don't skip the slash", b._slashing and b._line == 1)
	await _wait(1.8)
	_check("then the next bubble shows", not b._slashing and b._panel.visible and b._text.text == "NOW INSIDE YOU." and not b._red.visible)
	print("SLASH SELFTEST DONE (%d failed)" % _fails)
	get_tree().quit()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _check(name: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print(("PASS " if ok else "FAIL ") + name)
