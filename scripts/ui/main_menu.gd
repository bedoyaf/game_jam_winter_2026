extends Control

const Story := preload("res://scripts/story/story_state.gd")  # martin

@export var game_scene := ""   # scene to load on Play (res://scenes/<name>.tscn); empty = the story from basement meeting 1 (martin)
@export var menu_music := ""       # optional track name in content/music/


func _ready() -> void:
	%Play.pressed.connect(_on_play)
	%Settings.pressed.connect(%SettingsPanel.show)
	%Quit.pressed.connect(get_tree().quit)
	%Quit.visible = not OS.has_feature("web")  # no quitting a browser tab
	%Play.grab_focus()
	if menu_music != "":
		AudioManager.play_music(menu_music)


func _on_play() -> void:  # martin
	if game_scene != "":
		SceneManager.change_scene(game_scene)
		return
	Story.reset()
	Story.go_to_basement()
