extends Node
## Esc opens the in-game menu (Resume / Settings / Main Menu) in an act, the basement and a cutscene.
## Run: godot --headless --path . res://sandbox/jakub/pause_test/pause_selftest.tscn

const SCENES := [
	"res://scenes/outside/level_book/level_book.tscn",
	"res://scenes/basement/basement.tscn",
	"res://scenes/outside/cutscenes/starting_cutscene.tscn",
]

var _fails := 0


func _ready() -> void:
	for path in SCENES:
		var scene: Node = load(path).instantiate()
		add_child(scene)
		await get_tree().create_timer(0.5).timeout
		var menu: CanvasLayer = scene.find_children("PauseMenu*", "", true, false).front() if not scene.find_children("PauseMenu*", "", true, false).is_empty() else null
		if menu == null:
			for c in scene.get_children():
				if c.get_script() == preload("res://scripts/ui/pause_menu.gd"):
					menu = c
		_check("%s has the in-game menu" % path.get_file(), menu != null)
		if menu:
			_esc()
			await get_tree().process_frame
			_check("...Esc opens it and pauses", menu.visible and get_tree().paused)
			_check("...with Resume / Settings / Main Menu", menu.get_node("%Resume") != null and menu.get_node("%Settings") != null and menu.get_node("%MainMenu") != null)
			_esc()
			await get_tree().process_frame
			_check("...Esc again resumes", not menu.visible and not get_tree().paused)
		scene.queue_free()
		await get_tree().process_frame
	print("PAUSE SELFTEST DONE (%d failed)" % _fails)
	get_tree().quit()


func _esc() -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)


func _check(name: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print(("PASS " if ok else "FAIL ") + name)
