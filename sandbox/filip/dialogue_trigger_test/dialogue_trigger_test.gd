extends Node
## Headless test of DialogueTrigger (walk-in, interact prompt, requires_flag, sets_flag, once).
## Run: godot --headless --path . res://sandbox/filip/dialogue_trigger_test/dialogue_trigger_test.tscn

const State := preload("res://scripts/outside/level_book/level_book_state.gd")
const LEVEL := preload("res://scenes/outside/level_girl/level_girl.tscn")
const TRIGGER := preload("res://scenes/dialogue_trigger/dialogue_trigger.tscn")

var _failed := 0


func _ready() -> void:
	State.reset()
	var level: OutsideLevel = LEVEL.instantiate()
	_add_trigger(level, "walk_hi", DialogueTrigger.Mode.WALK_IN, 2000.0)
	var key := _add_trigger(level, "key_talk", DialogueTrigger.Mode.INTERACT, 11500.0)
	key.prompt = "Talk test"
	key.sets_flag = "talked"
	var gated := _add_trigger(level, "needs_flag", DialogueTrigger.Mode.INTERACT, 5500.0)
	gated.prompt = "Gated"
	gated.requires_flag = "talked"
	add_child(level)
	var d: Dialogue = level._dialogue
	d.load_file("res://sandbox/filip/dialogue_trigger_test/test_lines.json")
	d.add_speaker("Tester", level._player, Vector2(0.0, -1500.0))
	await _frames(5)
	d.stop()

	_place(level, 2000.0)
	await _frames(3)
	_check("walk-in trigger plays", d.is_playing("walk_hi"))
	d.stop()

	_place(level, 5500.0)
	await _frames(2)
	_check("gated prompt hidden without its flag", level._nearest_interact().get("prompt", "") != "Gated")

	_place(level, 11500.0)
	await _frames(2)
	_check("interact prompt shows", level._nearest_interact().get("prompt", "") == "Talk test")
	await _press()
	_check("interact starts the conversation", d.is_playing("key_talk"))
	_check("prompt hidden while it plays", level._nearest_interact().get("prompt", "") != "Talk test")
	for i in 1200:  # timed lines: wait for the end (at most 20 s)
		if not d.is_playing("key_talk"):
			break
		await _frames(1)
	_check("the conversation finishes", not d.is_playing("key_talk") and d.has_heard("key_talk"))
	_check("sets_flag set on finish", State.flag("talked"))
	_check("once conversation: prompt gone", level._nearest_interact().get("prompt", "") != "Talk test")

	_place(level, 5500.0)
	await _frames(2)
	_check("gated prompt shows once the flag is set", level._nearest_interact().get("prompt", "") == "Gated")

	print("DIALOGUE TRIGGER TEST DONE (%d failed)" % _failed)
	get_tree().quit(_failed)


func _add_trigger(level: Node, id: String, mode: DialogueTrigger.Mode, x: float) -> DialogueTrigger:
	var t: DialogueTrigger = TRIGGER.instantiate()
	t.dialogue_id = id
	t.mode = mode
	t.half_width = 300.0
	t.position = Vector2(x, 0.0)
	level.add_child(t)
	return t


func _place(level: OutsideLevel, x: float) -> void:
	level._player.global_position.x = x
	level._player.velocity = Vector2.ZERO


func _press() -> void:
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	Input.parse_input_event(e)
	await _frames(2)
	e = InputEventAction.new()
	e.action = "interact"
	e.pressed = false
	Input.parse_input_event(e)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failed += 1
