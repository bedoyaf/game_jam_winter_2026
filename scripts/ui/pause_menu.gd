extends CanvasLayer
## Drop pause_menu.tscn into any level. Esc toggles it: Resume / Settings / Main Menu / Quit (not on web).
## Shows the mouse while open and puts back the mouse mode the game had (e.g. captured in 3D).

var _mouse_before := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	hide()
	%Resume.pressed.connect(toggle)
	%Settings.pressed.connect(%SettingsPanel.show)
	%MainMenu.pressed.connect(func(): Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; SceneManager.change_scene("main_menu"))
	%Quit.pressed.connect(get_tree().quit)  # filip
	%Quit.visible = not OS.has_feature("web")  # a web page can't close itself


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if %SettingsPanel.visible:
			%SettingsPanel.hide()
		else:
			toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	if visible:
		_mouse_before = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		%Resume.grab_focus()
	else:
		Input.mouse_mode = _mouse_before
