extends Node
## Checks the new art wiring in the real levels: the doctor sits, gets up, walks, comes back, sleeps
## (acts 1 + 2); act 3 torches swap stick/flame and the candle moves to the hand. Prints PASS/FAIL.
## Run: godot --headless --path . res://sandbox/filip/art_test/art_test.tscn

const State := preload("res://scripts/outside/level_book/level_book_state.gd")

var _failed := 0


func _ready() -> void:
	await _act2()
	await _act2_sleeping()
	await _act1()
	await _act3()
	await _kids_flee()
	print("ART TEST DONE (%d failed)" % _failed)
	get_tree().quit()


func _act2() -> void:
	var level := await _load("res://scenes/outside/level_bones/level_bones.tscn")
	var doc: Node2D = level.get_node("%Doctor")
	_check("act 2: doctor sits at start", doc._on_seat and doc.texture in doc.sit_frames)
	_check("act 2: empty chair hidden while he sits", doc._seat != null and not doc._seat.visible)
	_check("act 2: street bench hidden", not level._street.bench.visible)
	level._on_light_switch()
	await _wait(3.0)
	_check("act 2: switch -> he gets up and walks", not doc._on_seat and doc.texture in doc.move_frames)
	_check("act 2: empty chair shows while he's up", doc._seat.visible)
	_check("act 2: chair stays at the seat", is_equal_approx(doc._seat.global_position.x, doc._seat_x))
	var back := await _until(func() -> bool: return doc._on_seat, 30.0)  # seated, he loops a routine (never idle)
	_check("act 2: he comes back and sits again", back and doc.texture in doc.sit_frames)
	_check("act 2: chair hidden again", not doc._seat.visible)
	await _unload(level)


func _act2_sleeping() -> void:
	var level := await _load("res://scenes/outside/level_bones/level_bones.tscn", ["skull_taken"])
	var doc: Node2D = level.get_node("%Doctor")
	await _wait(0.5)
	_check("act 2 way back: doctor sleeps (sleep frames)", doc.sleeping and doc._on_seat and doc.texture in doc.sleep_frames)
	level._on_light_switch()  # wakes him
	await _wait(0.5)
	_check("act 2 way back: light wakes him (sit frames)", not doc.sleeping and doc.texture in doc.sit_frames)
	await _unload(level)


func _act1() -> void:
	var level := await _load("res://scenes/outside/level_book/level_book.tscn")
	var doc: Node2D = level.get_node("%Doctor")
	_check("act 1: doctor sits in his armchair", doc._on_seat and doc.texture in doc.sit_frames)
	_check("act 1: seat is at the chair x", absf(doc._seat_x - level.CHAIR_X) < doc.SEAT_TOLERANCE)
	level._on_radio()
	await _wait(2.0)
	_check("act 1: radio -> he walks off, chair stays", not doc._on_seat and doc._seat.visible)
	var back := await _until(func() -> bool: return doc._on_seat and doc.is_idle(), 30.0)
	_check("act 1: he comes back and sits", back)
	await _unload(level)


func _act3() -> void:
	var level := await _load("res://scenes/outside/level_dog/level_dog.tscn")
	var torch: ParkLamp = level._torch
	_check("act 3: unlit torch shows the stick", not torch.enabled and torch._stick.visible)
	level._take_candle()
	await _wait(0.2)
	_check("act 3: candle moves to the hand", not level._candle.visible and level._hand_flame.visible)
	torch.toggle()  # the tentacle lights it
	await _wait(0.3)
	var bulb: AnimatedSprite2D = torch.get_node("%Bulb")
	_check("act 3: lit torch: flame burns, stick hidden", torch.enabled and not torch._stick.visible and bulb.is_visible_in_tree() and bulb.is_playing())
	await _unload(level)


func _load(path: String, flags: Array = []) -> Node:
	State.reset()
	State.level = path  # so OutsideLevel keeps the flags set below
	for f in flags:
		State.set_flag(f)
	var level: Node = load(path).instantiate()
	add_child(level)
	await _wait(0.5)
	return level


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		if cond.call():
			return true
		await _wait(0.1)
		t += 0.1
	return false


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failed += 1


## Frees the level before the next loads (levels find NPCs and covers by group).
func _unload(level: Node) -> void:
	remove_child(level)
	level.free()
	await get_tree().process_frame


func _kids_flee() -> void:
	var level := await _load("res://scenes/outside/level_bones/level_bones.tscn")
	var ben: Node2D = level.get_node("%Ben")
	var ground_y := ben.position.y
	level._frozen = true  # nobody catches the player meanwhile
	level._player.global_position.x = ben.global_position.x - 1500.0
	await _wait(0.3)
	level._on_shadow(1)
	await _wait(1.0 + level.vanish_time * 0.5)  # their delay, then halfway
	_shot("flee_mid")
	_check("kids flee: halfway, shrinking", ben.scale.x < 0.9 and ben.scale.x > level.vanish_scale)
	_check("kids flee: feet stay on the ground", is_equal_approx(ben.position.y, ground_y))
	_check("kids flee: quick run cycle", is_equal_approx(ben.idle_fps, level.vanish_fps))
	await _wait(level.vanish_time * 0.4)
	_shot("flee_late")
	await _wait(level.vanish_time * 0.2 + 0.5)
	_check("kids flee: gone at the end", not ben.active and not ben.visible)
	await _unload(level)


## Windowed runs only: saves the screen to sandbox/filip/art_test/<name>.png.
func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://sandbox/filip/art_test/%s.png" % name)
