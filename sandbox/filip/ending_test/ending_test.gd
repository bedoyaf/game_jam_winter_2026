extends Node
## Headless: each basement ending plays its own cutscene, which leads to its own game over screen.
## Run: godot --headless --path . res://sandbox/filip/ending_test/ending_test.tscn
const BASEMENT := "res://scenes/basement/basement.tscn"
const CASES := {
	ShoggothMonologue.Ending.GOOD: ["good_ending_cutscene.tscn", "res://scenes/game_over/good_ending.tscn"],
	ShoggothMonologue.Ending.NEUTRAL: ["neutral_ending_cutscene.tscn", "res://scenes/game_over/neutral_ending.tscn"],
	ShoggothMonologue.Ending.BAD: ["bad_ending_cutscene.tscn", "res://scenes/game_over/bad_ending.tscn"],
}
var _failed := 0

func _ready() -> void:
	await get_tree().process_frame
	var dummy := Node.new()  # survive scene changes: the stand-in gets replaced, not this node
	reparent(get_tree().root)
	get_tree().root.add_child(dummy)
	get_tree().current_scene = dummy
	for ending in CASES:
		var name: String = ShoggothMonologue.Ending.keys()[ending]
		SceneManager.change_scene(BASEMENT, 0.01)
		await _wait(1.5)
		var b := get_tree().current_scene
		var scene: String = {ShoggothMonologue.Ending.GOOD: b.good_ending_scene, ShoggothMonologue.Ending.NEUTRAL: b.neutral_ending_scene, ShoggothMonologue.Ending.BAD: b.bad_ending_scene}[ending]
		b._end_game(scene, ending)
		await _wait(1.5)
		var cut := get_tree().current_scene
		_check("%s ending plays %s" % [name, CASES[ending][0]], cut.scene_file_path.ends_with(CASES[ending][0]))
		cut.end()
		await _wait(1.5)
		_check("%s cutscene -> %s" % [name, CASES[ending][1].get_file()], get_tree().current_scene.scene_file_path == CASES[ending][1])
	print("ENDING TEST DONE (%d failed)" % _failed)
	get_tree().quit(_failed)

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok: _failed += 1
