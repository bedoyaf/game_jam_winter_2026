extends CanvasLayer
## Drop pause_menu.tscn into any level. Esc toggles it.


func _ready() -> void:
	hide()
	%Resume.pressed.connect(toggle)
	%Settings.pressed.connect(%SettingsPanel.show)
	%MainMenu.pressed.connect(func(): SceneManager.change_scene("main_menu"))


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
		%Resume.grab_focus()
