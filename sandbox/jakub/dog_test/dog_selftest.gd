extends Node
## Headless playthrough of act 3 (level_dog): candle, lamps, the dark, Buddy, the lamps going out,
## the garden gate, the plush dog.
## Run: godot --headless --path . res://sandbox/jakub/dog_test/dog_selftest.tscn
## Prints the dark gaps between lamps (seconds in the dark incl. the tentacle, at the park's
## slower walk) and how far the lamp shutoff wave stays behind you, for tuning.

const LEVEL := preload("res://scenes/outside/level_dog/level_dog.tscn")
const State := preload("res://scripts/outside/level_book/level_book_state.gd")
const Story := preload("res://scripts/story/story_state.gd")
const S := 990.0 / 56.0
const WALK := 170.0  ## proto px / s
const TENTACLE_TIME := 1.1  ## stop, reach out, light

var _level: OutsideLevel
var _player: CharacterBody2D
var _fails := 0
var _walk_speed := 0.0


func _ready() -> void:
	SceneManager._busy = true  # the act end goes straight to the basement; keep this test scene
	State.reset()
	_level = LEVEL.instantiate()
	add_child(_level)
	await get_tree().process_frame
	_player = _level.get_node("%Player")
	_walk_speed = _player.walk_speed
	var street: Street = _level.get_node("%Street")
	var lamps := street.park_lamps
	var dog: Node2D = _level.get_node("%Buddy")
	_check("starts at the hatch", absf(_player.global_position.x - 230.0 * S) < 1.0)
	_check("the entrance lamp burns, the rest are dark", lamps[0].enabled and not lamps[1].enabled and not lamps[6].enabled)

	# 1. The candle.
	_check("without the candle the lamps won't light", not lamps[1].can_light)
	_target(lamps[1]).activate()
	_check("...and the tentacle does nothing", not lamps[1].enabled)
	_place(2010)
	await _wait(0.2)
	_check("take-the-candle prompt", str(_level._nearest_interact().get("prompt", "")) == "Take the candle")
	_interact()
	_check("you hold the candle", State.flag("has_candle") and lamps[1].can_light and _level.get_node("%HandFlame").visible)
	_check("the candle's own light doesn't count as lit", not _level.is_point_lit(Vector2(2300.0 * S, OutsideLevel.STAND_POINT)))

	await _wait(0.1)  # a park lamp enables its target in its own _process
	_target(_level.get_node("%Torch")).activate()
	_check("the practice torch by the sign lights", (_level.get_node("%Torch") as ParkLamp).enabled)

	# 2. The dark meter (DARK_TIME s to full).
	_place(2300)
	await _wait(3.5)
	_check("in the dark the meter fills", _level._dark > 0.3 and not _level._frozen)
	_check("you wade slower in the park", _player.walk_speed < 0.7 * _walk_speed)
	_place(1990)
	await _wait(1.5)
	_check("back in the light it drains", _level._dark < 0.15)
	_check("...and you walk at full speed again", is_equal_approx(_player.walk_speed, _walk_speed))

	# 3. Lamp spacing: every dark gap fits the meter (walking at the park's slower speed).
	for pair in [[0, 1], [1, 2], [2, 3], [3, 4], [4, 6]]:
		var t := _gap(lamps, pair[0], pair[1])
		_check("way there: lamp %d -> %d in the dark %.1f s (< %.1f)" % [pair[0], pair[1], t, _level.DARK_TIME], t < _level.DARK_TIME)
	for pair in [[6, 4], [4, 3], [3, 2], [2, 1], [1, 0]]:
		var t := _gap(lamps, pair[0], pair[1])
		_check("way back: lamp %d -> %d in the dark %.1f s (< %.1f)" % [pair[0], pair[1], t, _level.DARK_TIME_BACK], t < _level.DARK_TIME_BACK)
	# The shutoff wave (far end first) must stay behind someone walking out steadily from Buddy.
	var by_x: Array = lamps.duplicate()
	by_x.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x > b.global_position.x)
	var slack := INF
	for k in by_x.size():
		var reach_t: float = (_level.DOG_X - (by_x[k] as Node2D).global_position.x) / S / (WALK * _level.FOREST_SPEED)
		slack = minf(slack, _level.SHUTOFF_DELAY + k * _level.SHUTOFF_INTERVAL - reach_t)
	_check("walking out with Buddy, the lamps go out behind you (%.1f s to spare)" % slack, slack > 0.0)
	for l in lamps:
		l.enabled = false
	lamps[0].light(false)

	# 4. Lighting and burning down.
	_place(1900)
	_target(lamps[1]).activate()
	_target(lamps[3]).activate()
	_check("the tentacle lights a lamp", lamps[1].enabled and lamps[3].enabled)
	await _wait(lamps[1].burn_time + 0.3)
	_check("an orange lamp flickers after a while", lamps[1].is_dying())
	await _wait(lamps[1].die_time + 0.1)
	_check("...and goes out", not lamps[1].enabled)
	_check("a yellow lamp holds", lamps[3].enabled and not lamps[3].is_dying())
	var heard: Array[String] = []
	_level._dialogue.line_started.connect(func(id: String, _i: int, _w: String, _t: String) -> void: heard.append(id))
	_target(lamps[5]).activate()
	await _wait(1.0)
	_check("the trap lamp is blown out at once", not lamps[5].enabled and "lamp_trap" in heard)

	# 5. Buddy, and the lamps going out behind you.
	_place(4400)
	await _wait(0.2)
	_check("found Buddy", State.flag("dog_found"))
	var found_at := Time.get_ticks_msec() / 1000.0
	_place(1900)  # outside the park, safe from the dark
	dog.global_position.x = 2300.0 * S
	await _wait(0.1)
	_check("leaving the park with Buddy you leave the candle", not State.flag("has_candle") and _level.get_node("%Candle").visible)
	_place(1600)
	await _wait(3.5)
	_check("Buddy follows you", absf(dog.global_position.x - _player.global_position.x) <= _level.FOLLOW_GAP + 1.0)
	_check("Buddy shows in the inventory", "Buddy" in _level._carried_item())
	var far: ParkLamp = by_x[0]
	var next: ParkLamp = by_x[1]
	await _wait(_level.SHUTOFF_DELAY + 0.3 - (Time.get_ticks_msec() / 1000.0 - found_at))
	_check("after a while the farthest lamp goes out for good", (far.is_dying() or not far.enabled) and not far.can_light)
	_check("...the next one can still be lit", next.can_light)
	await _wait(_level.SHUTOFF_INTERVAL)
	_check("...then the next one goes", not next.can_light)

	# 6. The gate (starts closed; the button on the house wall swings it).
	var button: TentacleTarget = street.gate_button
	_check("the gate starts closed", not State.flag("gate_open") and not _level._gate_block.disabled)
	_check("the gate button is in reach from the garden", _reaches(1600, button))
	_place(1600)
	button.activate()
	await _wait(0.2)
	_check("the button opens the gate", State.flag("gate_open") and _level._gate_block.disabled)
	_place(1300)
	await _wait(2.0)
	_check("Buddy left the garden with you", not _level._in_garden(dog.global_position.x))
	button.activate()
	_check("gate closed with Buddy outside: nothing", not State.flag("gate_open") and not State.flag("dog_locked"))
	button.activate()
	_check("gate open again", State.flag("gate_open"))
	_place(1650)
	await _wait(1.5)
	_check("Buddy is in the garden with you", _level._in_garden(dog.global_position.x))
	button.activate()
	_check("gate closed with Buddy in the garden: he's home", State.flag("dog_locked") and not State.flag("gate_open"))
	await _wait(2.5)
	_check("Buddy goes to his kennel (%.0f vs %.0f)" % [dog.global_position.x / S, _level._kennel_x() / S],
			absf(dog.global_position.x - _level._kennel_x()) < 1.0)

	# 7. The old man comes out by himself.
	var t := 0.0
	while t < 8.0 and not State.flag("gave_dog"):
		await get_tree().process_frame
		t += get_process_delta_time()
	_check("the commotion brings the old man out with the plush dog", State.flag("gave_dog") and State.flag("has_plushie"))
	await _wait(1.0)
	_check("he stands at his door", _level.get_node("%OldMan").visible)
	var plush: Sprite2D = _level.get_node("%Plush")
	var held: Sprite2D = _level.get_node("%HeldPlush")
	_check("he holds out the plush dog", plush.visible and not held.visible)
	t = 0.0
	while t < 16.0 and not held.visible:
		await get_tree().process_frame
		t += get_process_delta_time()
	_check("...and hands it to you", held.visible and not plush.visible)
	_place(230)
	await _wait(0.3)
	_check("deliver prompt", str(_level._nearest_interact().get("prompt", "")) == "Give the bogeyman what you carry")
	_interact()
	_check("delivered at the hatch: act over, fake noted, no end screen", _level._ended and Story.brought_real[3] == false and _level._big_label.text == "")
	_check("the plush dog is given away", not held.visible)

	# 8. Respawning at a park checkpoint lights its lamp; too long in the dark: eaten (last: it reloads).
	State.reset()
	State.level = LEVEL.resource_path
	State.set_flag("has_candle")
	State.save_checkpoint("middle")
	_level.queue_free()
	await get_tree().process_frame
	_level = LEVEL.instantiate()
	add_child(_level)
	await get_tree().process_frame
	_player = _level.get_node("%Player")
	_check("respawn at the middle checkpoint", absf(_player.global_position.x - 3320.0 * S) < 1.0)
	_check("...under its lit lamp", (_level.get_node("%Street") as Street).park_lamps[3].enabled and not _level._frozen)
	_place(2400)
	await _wait(_level.DARK_TIME + 0.5)
	_check("left in the dark you're eaten", _level._frozen and _level._big_label.text == "EATEN")
	print("DOG SELFTEST DONE (%d failed)" % _fails)
	get_tree().quit()


## Seconds in the dark going from lamp a (lit) to lamp b: walk from a's last lit point to where b
## is in reach, plus the time to light it.
func _gap(lamps: Array[ParkLamp], a: int, b: int) -> float:
	for l in lamps:
		l.enabled = false
	lamps[a].enabled = true
	var d := signf(lamps[b].global_position.x - lamps[a].global_position.x)
	var x := lamps[a].global_position.x / S
	while _level.is_point_lit(Vector2(x * S, OutsideLevel.STAND_POINT)):
		x += d * 2.0
	var last_lit := x - d * 2.0
	while not _reaches(x, _target(lamps[b])) and (x - lamps[b].global_position.x / S) * d < 0.0:
		x += d * 2.0
	return maxf(0.0, (x - last_lit) * d) / (WALK * _level.FOREST_SPEED) + TENTACLE_TIME


func _target(lamp: ParkLamp) -> TentacleTarget:
	return lamp.get_node("%TentacleTarget")


func _check(name: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print(("PASS " if ok else "FAIL ") + name)


func _place(x: float) -> void:
	Input.action_release("crouch")
	_player.global_position = Vector2(x * S, 0.0)
	_player.velocity = Vector2.ZERO


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _reaches(x: float, target: TentacleTarget) -> bool:
	var tentacle: Node2D = _level.get_node("%Tentacle")
	return Vector2(x * S, OutsideLevel.TENTACLE_Y).distance_to(target.global_position) <= tentacle.reach


func _interact() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	_level._unhandled_input(ev)
