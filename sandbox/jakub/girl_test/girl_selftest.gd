extends Node
## Headless playthrough of act 4 (level_girl): the count, past Dad and Mom, the attic, the escort
## back to home base, the doll; then the window route to the hatch, and the front-door cheat.
## Run: godot --headless --path . res://sandbox/jakub/girl_test/girl_selftest.tscn
## The player walks with real input (so the girl's replay is real); it waits for the searchers' moves.

const LEVEL := preload("res://scenes/outside/level_girl/level_girl.tscn")
const State := preload("res://scripts/outside/level_book/level_book_state.gd")
const Story := preload("res://scripts/story/story_state.gd")
const S := 990.0 / 56.0
const H := 3000.0  ## house, proto px
const A := 5000.0  ## attic

var _level: OutsideLevel
var _player: CharacterBody2D
var _fails := 0
var _heard: Array[String] = []


func _ready() -> void:
	SceneManager._busy = true  # the act end goes straight to the basement; keep this test scene
	await _new("start", [])
	var dad: Node2D = _level.get_node("%Dad")
	var mom: Node2D = _level.get_node("%Mom")
	var girl: Node2D = _level.get_node("%Girl")
	var dad_s: Dictionary = _level._searchers[0]
	var mom_s: Dictionary = _level._searchers[1]
	_check("starts at the hatch", absf(_player.global_position.x - 230.0 * S) < 1.0)

	# 1. The street and the count.
	_place(530)
	await _wait(0.1)
	_check("her window is shut from outside", str(_level._nearest_interact().get("prompt", "")) != "Climb in her window")
	_place(420)
	await _wait(0.1)
	_interact()
	await _wait(0.8)
	_check("in through the front door", absf(_player.global_position.x - (H + 30.0) * S) < 1.0)
	_check("Dad counts at home base, eyes covered", dad.view_range == 0.0 and dad.facing == -1 and not _level._frozen)
	await _walk(H + 605.0)
	_crouch(true)
	await _wait(0.3)
	_check("reached the sofa before he stops counting", dad.view_range == 0.0 and _level.in_cover(_level.player_point()))
	await _until(func() -> bool: return dad.view_range > 0.0, 3.0)
	_check("he stops counting and says home base is the front door", "home_base_rule" in _heard)

	# 2. Past Dad: lamp off once he has checked the coats, slip into the dark corner by the kitchen.
	await _until(func() -> bool: return dad_s["idx"] == 2, 12.0)
	_check("he checked the coats first (the hint is queued)", State.flag("hint_spots") and not _level._frozen)
	var living: Lamp = _level.get_node("%LivingLamp")
	_check("the living-room lamp is in reach from the sofa", _reaches(H + 605.0, true, living.get_node("%TentacleTarget")))
	living.get_node("%TentacleTarget").activate()
	_check("lamp off: the living room is dark", not living.enabled and not _level.is_point_lit(Vector2((H + 700.0) * S, OutsideLevel.STAND_POINT)))
	_crouch(false)
	await _walk(H + 865.0)
	_check("the corner by the kitchen door is dark", not _level.is_point_lit(_level.player_point()))
	await _until(func() -> bool: return living.enabled, 6.0)
	_check("Dad relights it and doesn't see you in the corner", living.enabled and not _level._frozen)

	# 3. Past Mom: into the table behind her, then the kettle.
	await _until(func() -> bool: return mom_s["dir"] == 1 and mom_s["idx"] == 2 and mom.global_position.x > (H + 1015.0) * S, 15.0)
	await _walk(H + 1000.0)
	_crouch(true)
	await _wait(0.4)
	_check("under the table behind her back", not _level._frozen and _level.in_cover(_level.player_point()))
	var kettle: TentacleTarget = _level.get_node("%KettleTarget")
	_check("the kettle is in reach from the table", _reaches(H + 1000.0, true, kettle))
	await _until(func() -> bool: return mom_s["dir"] == -1 and mom.global_position.x < (H + 1130.0) * S, 8.0)
	kettle.activate()
	_check("the kettle lures her", "mom_kettle" in _heard)
	await _until(func() -> bool: return mom.global_position.x < (H + 985.0) * S, 5.0)
	_crouch(false)
	await _walk(H + 1250.0)
	await _wait(0.2)
	_check("slipped behind her into the nook: checkpoint", not _level._frozen and State.checkpoint == "nook")

	# 4. The attic.
	_interact()
	await _wait(0.8)
	_check("up the ladder", absf(_player.global_position.x - (A + 60.0) * S) < 1.0)
	_place(A + 340.0)
	await _wait(0.1)
	_check("whisper prompt at the chest", str(_level._nearest_interact().get("prompt", "")).begins_with("Whisper"))
	_interact()
	_check("she comes out", State.flag("girl_found") and girl.active and "girl_found" in _heard)
	await _wait(0.5)
	_place(A + 60.0)
	await _wait(1.2)
	_check("she copies you a second later", absf(girl.global_position.x - (A + 60.0) * S) < 1.0)
	_interact()
	await _wait(0.8)
	_check("down the ladder together", absf(girl.global_position.x - _player.global_position.x) < 1.0 and State.checkpoint == "nook")

	# 5. Way back through the kitchen: the lamp by the nook, cross her in the dark.
	var kitchen: Lamp = _level.get_node("%KitchenLamp")
	_check("the kitchen lamp is in reach from the nook", _reaches(H + 1250.0, false, kitchen.get_node("%TentacleTarget")))
	await _until(func() -> bool: return mom.global_position.x < (H + 960.0) * S, 12.0)
	kitchen.get_node("%TentacleTarget").activate()
	await _walk(H + 865.0)
	await _wait(1.3)
	_check("both through the dark kitchen", not _level._frozen and absf(girl.global_position.x - _player.global_position.x) < 2.0 * S)

	# 6. Way back past Dad: into the sofa behind him, lamp off, past him in the dark, home base.
	await _until(func() -> bool: return dad_s["dir"] == -1 and dad.global_position.x < (H + 555.0) * S, 25.0)
	await _walk(H + 605.0)
	_crouch(true)
	await _wait(1.4)
	_check("both in the sofa behind his back", not _level._frozen and _level._girl_crouching)
	await _until(func() -> bool: return dad_s["dir"] == 1 and dad_s["idx"] == 2 and dad.global_position.x < (H + 400.0) * S, 20.0)
	_check("he checked the coats on his way back", not _level._frozen)
	living.get_node("%TentacleTarget").activate()
	await _until(func() -> bool: return dad.global_position.x > (H + 650.0) * S, 8.0)
	_crouch(false)
	await _walk(H + 100.0)
	await _until(func() -> bool: return State.flag("won"), 3.0)
	_check("she touches home base: she wins, you get her doll", State.flag("won") and State.flag("has_doll") and "girl_wins" in _heard)
	await _wait(1.0)
	_check("nobody catches you while they celebrate", not _level._frozen and dad.view_range == 0.0)
	_place(H + 25.0)
	await _wait(0.1)
	_interact()
	await _wait(0.8)
	_place(230)
	await _wait(0.1)
	_interact()
	_check("doll delivered at the hatch: act over, fake noted", _level._ended and Story.brought_real[4] == false and _level._big_label.text == "")

	# 7. The window route: take her out and to the hatch (no good deed).
	await _new("attic", ["girl_found"])
	girl = _level.get_node("%Girl")
	_check("respawn in the attic with her", girl.active and _level._girl_following())
	_place(A + 620.0)
	await _wait(0.1)
	_interact()
	await _wait(0.8)
	_check("out of the window, she comes along", absf(_player.global_position.x - 530.0 * S) < 1.0
			and absf(girl.global_position.x - 530.0 * S) < 1.0 and State.flag("window_open"))
	_check("the window can be climbed back in", str(_level._nearest_interact().get("prompt", "")) == "Climb in her window")
	await _walk(230.0)
	await _wait(0.1)
	_interact()
	_check("the girl delivered at the hatch", _level._ended and Story.brought_real[4] == true)

	# 8. Hiding in a spot as he checks it: found (probe, the level is freed before it reloads).
	await _new("hall", [])
	dad = _level.get_node("%Dad")
	dad_s = _level._searchers[0]
	await _walk(H + 335.0)
	_crouch(true)
	await _until(func() -> bool: return _level._frozen, 14.0)
	_check("staying in the coats: he looks in and finds you", _level._frozen and "caught_dad" in _heard)
	_crouch(false)

	# 9. Out the window with her, in by the front door: caught (last: it reloads).
	await _new("window_out", ["girl_found", "window_open"])
	_place(420)
	await _wait(0.1)
	_interact()
	_check("in the front door with her: caught at once", _level._frozen and _level._big_label.text == "CAUGHT" and "caught_front_door" in _heard)
	print("GIRL SELFTEST DONE (%d failed)" % _fails)
	get_tree().quit()


func _new(spawn: String, flags: Array) -> void:
	if _level:
		_level.queue_free()
		await get_tree().process_frame
	State.reset()
	State.level = LEVEL.resource_path
	for f in flags:
		State.set_flag(f)
	State.save_checkpoint(spawn)
	_heard.clear()
	_level = LEVEL.instantiate()
	add_child(_level)
	await get_tree().process_frame
	_player = _level.get_node("%Player")
	_level._dialogue.line_started.connect(func(id: String, _i: int, _w: String, _t: String) -> void: _heard.append(id))


## Walks with real input to x (proto px); stops early if caught.
func _walk(x: float, timeout := 12.0) -> void:
	var target := x * S
	var action := "move_right" if target > _player.global_position.x else "move_left"
	Input.action_press(action)
	var t := 0.0
	while t < timeout and not _level._frozen:
		if (action == "move_right") == (_player.global_position.x >= target):
			break
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release(action)
	await get_tree().physics_frame


func _until(cond: Callable, timeout: float) -> void:
	var t := 0.0
	while t < timeout and not cond.call() and not _level._frozen:
		await get_tree().process_frame
		t += get_process_delta_time()


func _crouch(on: bool) -> void:
	if on:
		Input.action_press("crouch")
	else:
		Input.action_release("crouch")


func _check(name: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print(("PASS " if ok else "FAIL ") + name)


func _place(x: float) -> void:
	_player.global_position = Vector2(x * S, 0.0)
	_player.velocity = Vector2.ZERO


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _reaches(x: float, crouch: bool, target: TentacleTarget) -> bool:
	var tentacle: Node2D = _level.get_node("%Tentacle")
	var origin := Vector2(x * S, OutsideLevel.TENTACLE_CROUCH_Y if crouch else OutsideLevel.TENTACLE_Y)
	return origin.distance_to(target.global_position) <= tentacle.reach


func _interact() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	_level._unhandled_input(ev)
