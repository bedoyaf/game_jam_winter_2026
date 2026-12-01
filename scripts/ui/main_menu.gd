extends Control

@export var game_scene := "game"   # scene to load on Play (res://scenes/<name>.tscn)
@export var menu_music := ""       # optional track name in content/music/


func _ready() -> void:
	%Play.pressed.connect(func(): SceneManager.change_scene(game_scene))
	%Settings.pressed.connect(%SettingsPanel.show)
	%Quit.pressed.connect(get_tree().quit)
	%Quit.visible = not OS.has_feature("web")  # no quitting a browser tab
	%Play.grab_focus()
	if menu_music != "":
		AudioManager.play_music(menu_music)
