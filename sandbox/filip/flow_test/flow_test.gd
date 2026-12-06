extends Node
## Temp flow check: menu Play -> intro cutscene -> basement; ending cutscenes -> menu.
const Story := preload("res://scripts/story/story_state.gd")
var _fails := 0

func _ready() -> void:
	await get_tree().process_frame
	# Survive scene changes: move out of the current scene, leave a stand-in to be replaced.
	var dummy := Node.new()
	reparent(get_tree().root)
	get_tree().root.add_child(dummy)
	get_tree().current_scene = dummy
	SceneManager.change_scene("res://scenes/main_menu.tscn", 0.01)
	await _wait(1.0)
	var menu := get_tree().current_scene
	_check("starts at the menu", menu.scene_file_path == "res://scenes/main_menu.tscn")
	menu._on_play()
	await _wait(1.5)
	_check("Play -> intro cutscene", get_tree().current_scene.scene_file_path.ends_with("starting_cutscene.tscn"))
	get_tree().current_scene.end()
	await _wait(2.0)
	var b := get_tree().current_scene
	_check("intro -> basement meeting 1", b.scene_file_path.ends_with("basement.tscn") and b.meeting == 1 and Story.active)
	b._leave()  # climb out after meeting 1
	await _wait(1.5)
	if Story.PLAY_FIRST_EXIT_CUTSCENE:
		_check("first basement exit -> exit cutscene", get_tree().current_scene.scene_file_path.ends_with("basement_exit_cutscene.tscn"))
		get_tree().current_scene.end()
		await _wait(2.0)
	var act1 := get_tree().current_scene
	_check("exit cutscene -> act 1", act1.scene_file_path.ends_with("level_book.tscn"))
	var pm := act1.get_node_or_null("PauseMenu")
	_check("pause menu has Quit", pm != null and pm.get_node_or_null("%Quit") != null)
	SceneManager.change_scene("res://scenes/outside/level_girl/level_girl.tscn", 0.01)
	await _wait(1.5)
	var girl := get_tree().current_scene
	var coats: Control = girl.get_node("%Coats")
	_check("standing behind the wardrobe is cover", girl.in_cover(Vector2(coats.get_global_rect().get_center().x, girl.STAND_POINT)))
	for e in [ShoggothMonologue.Ending.GOOD, ShoggothMonologue.Ending.NEUTRAL, ShoggothMonologue.Ending.BAD]:
		var want: String = Story.ENDING_CUTSCENES.get(e, Story.AFTER_ENDING)
		print("ending ", ShoggothMonologue.Ending.keys()[e], " -> ", want.get_file())
		_check("ending scene exists", ResourceLoader.exists(want))
	SceneManager.change_scene("res://scenes/outside/cutscenes/good_ending_cutscene.tscn", 0.01)
	await _wait(1.0)
	get_tree().current_scene.end()
	await _wait(1.5)
	_check("good ending -> its game over screen", get_tree().current_scene.scene_file_path == "res://scenes/game_over/good_ending.tscn")
	print("FLOW TEST DONE (%d failed)" % _fails)
	get_tree().quit()

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: _fails += 1
