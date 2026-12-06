extends Node
## Main menu check: a button press sends the tentacle in from off-screen; the action runs on the tug.
## Run: godot --headless --path . res://sandbox/jakub/menu_test/menu_selftest.tscn
## Windowed with `-- --shot=<file.png>` it also saves a screenshot mid-reach.

const MENU := preload("res://scenes/main_menu.tscn")

var _fails := 0


func _ready() -> void:
	var shot := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot = arg.substr(7)
	var menu: Node = MENU.instantiate()
	add_child(menu)
	await get_tree().process_frame
	var tentacle: Node2D = menu.get_node("%Tentacle")
	var settings: Button = menu.get_node("%Settings")
	var panel: Control = menu.get_node("%SettingsPanel")
	_check("title", (menu.get_node("%Title") as Label).text == "She will be ok...")
	settings.pressed.emit()
	var slither: AudioStreamPlayer = menu._slither
	var size := menu.get_viewport().get_visible_rect().size
	var start := tentacle.position
	_check("the tentacle starts off-screen", start.x < 0.0 or start.x > size.x or start.y > size.y)
	_check("...and reaches for the button", tentacle.is_busy())
	_check("nothing happens before the tug", not panel.visible)
	await get_tree().create_timer(0.55).timeout
	if shot != "":
		get_viewport().get_texture().get_image().save_png(shot)
	await get_tree().create_timer(0.6).timeout
	_check("the tug opens the settings", panel.visible)
	await get_tree().create_timer(0.6).timeout
	_check("the tentacle went back", not tentacle.is_busy())
	_check("the slither sound played and faded out with it", slither != null and not slither.playing)
	print("MENU SELFTEST DONE (%d failed)" % _fails)
	get_tree().quit()


func _check(name: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print(("PASS " if ok else "FAIL ") + name)
