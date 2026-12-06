extends Node
## Headless playthrough of act 2 (level_bones): every beat's rule, in order.
## Run: godot --headless --path . res://sandbox/jakub/bones_test/bones_selftest.tscn
## "would catch" = lit and an NPC sees you (ignoring their notice_time); those probes pause the
## level so it doesn't reload. Positions follow Filip's layout (bench = the doctor's scene x).

const LEVEL := preload("res://scenes/outside/level_bones/level_bones.tscn")
const State := preload("res://scripts/outside/level_book/level_book_state.gd")
const Story := preload("res://scripts/story/story_state.gd")
const S := 990.0 / 56.0

var _level: OutsideLevel
var _player: CharacterBody2D
var _fails := 0


func _ready() -> void:
	SceneManager._busy = true  # the act end goes straight to the basement; keep this test scene
	_level = LEVEL.instantiate()
	add_child(_level)
	await get_tree().process_frame
	_player = _level.get_node("%Player")
	var street: Street = _level.get_node("%Street")
	var doctor: Node2D = _level.get_node("%Doctor")
	var tentacle: Node2D = _level.get_node("%Tentacle")
	_check("starts at the hatch", absf(_player.global_position.x - 230.0 * S) < 1.0)

	# 0. The patrol between your house and the clinic, and the checkpoint past him.
	var patrol: Node2D = _level.get_node("%Patrol")
	_level.set_process(false)
	patrol.global_position.x = -7000.0
	_place(-7200.0 / S, true)  # crouched in ClinicBushes2 (-8552..-6784)
	for i in 3:
		await get_tree().physics_frame
	_check("crouched in the bushes right next to the patrol: safe", not _level.npc_touches(patrol, _level.player_point()))
	patrol.global_position.x = -5500.0
	_place(-5300.0 / S, false)
	for i in 3:
		await get_tree().physics_frame
	_check("right next to the patrol in the open: caught, lit or not", _level.npc_touches(patrol, _level.player_point()))
	_place(-4500.0 / S, false)
	_check("a few steps away he only catches you by sight", not _level.npc_touches(patrol, _level.player_point()))
	var spawns: Node = _level.get_node("%Spawns")
	_check("a checkpoint past the patrol, out of his sight", spawns.has_node("patrol") and (spawns.get_node("patrol") as Node2D).global_position.x < -9438.0 - patrol.view_range)

	# 1. Doctor under his lamp (bench -1085, switch -861, bushes -1041..-941).
	var bench_x := doctor.global_position.x
	_check("the doctor is quiet until you see him", doctor.is_idle())
	_place(bench_x / S + 240.0, true)  # ~4200 units east of him: on screen
	_level._check_triggers()
	_check("once he is on screen he starts talking", not doctor.is_idle())
	_level.set_process(true)
	_check("his lamp lights the switch", _level.is_point_lit(Vector2(street.light_switch.global_position.x, OutsideLevel.STAND_POINT)))
	var seen_x: float = (bench_x + doctor.view_range * 0.85) / S  # in his light, just inside his view
	_check("in his light, %.0f px from him, he sees you" % (seen_x - bench_x / S), await _probe(seen_x, false, true) == "caught")
	_check("he can't see as far as the switch", absf(street.light_switch.global_position.x - bench_x) > doctor.view_range)
	_check("at the edge of his light you're lit but out of his sight", await _probe(-770, false) == "lit")
	_check("the switch is in reach from there", _reaches(-770, false, street.light_switch))
	_place(-770, false)
	street.light_switch.activate()
	_check("the switch puts his lamp out", not street.clinic_lamp.enabled)
	_place(-990, true)  # into the bushes by his bench, in the dark
	await _wait(6.5)
	_check("he walks past the bushes with a candle and doesn't see you", not _level._frozen and doctor.global_position.x > -900.0 * S)
	_place(-1300, false)  # behind his back, into the dark past the clinic
	await _wait(3.0)
	_check("he relights his lamp at the switch", street.clinic_lamp.enabled)
	await _wait(7.0)
	_check("slipped past: he sits again, you're gone", not _level._frozen and doctor.is_idle() == false and absf(doctor.global_position.x - bench_x) < 1.0)

	# 2. The sleeping guard.
	var radio: TentacleTarget = _level.get_node("%RadioTarget")
	_check("walking past the sleeping guard is safe", await _probe(-2000, false) != "caught")
	_place(-1880, false)
	_level.set_process(false)
	radio.activate()
	await _wait(1.0)
	_check("the radio wakes him and he'd catch you", _would_catch() != null and _would_catch().npc_name == "Guard")
	_check("the radio plays music", _level._radio_music != null and _level._radio_music.playing)
	await _wait(4.5)
	_check("...then he falls asleep again", _would_catch() == null)
	_check("...and switches the radio music off", _level._radio_music == null)
	_level.set_process(true)

	# 3. The lookout and the tree's eyes.
	var eyes: TentacleTarget = _level.get_node("%EyesTarget")
	_check("standing by the gravestones, the lookout sees you", await _probe(-2420, false, true) == "caught")
	_check("crouched in the gravestones you're hidden", await _probe(-2440, true) != "caught")
	_check("the lamp is out of reach from the gravestones", not _reaches(-2440, true, street.grave_lamp_1.get_node("%TentacleTarget")))
	_check("the tree's eyes are in reach", _reaches(-2440, true, eyes))
	_place(-2440, true)
	eyes.activate()
	await _wait(4.0)
	_check("the lookout runs off", State.flag("pete_fled") and not _level.get_node("%Pete").active)

	# 4. First cinema (projector faces left, kids' backs to you).
	var p1: Projector = _level.get_node("%Projector1")
	_check("hidden in the crates", await _probe(-3180, true) != "caught")
	_check("in front of the kids the beam gives you away", await _probe(-3420, false, true) == "caught")
	_check("the beam is in reach from the crates", _reaches(-3180, true, p1.get_node("%BeamTarget")))
	_place(-3180, true)
	p1.get_node("%BeamTarget").activate()
	_check("a tentacle in the beam casts a shadow", p1._shadow_left > 0.0)
	await _wait(5.0)
	_check("the first audience runs", State.flag("cinema_1_fled") and not _level.get_node("%Ben").active and not _level.get_node("%Lucy").active)

	# 5. Second cinema (projector faces right, the kids face you, the lamp lights over the bushes).
	var p2: Projector = _level.get_node("%Projector2")
	var lamp_2: Lamp = street.grave_lamp_2
	_check("by the screen you're lit but too far to be seen", await _probe(-3800, false) == "lit")
	_check("the second lamp is in reach from there", _reaches(-3800, false, lamp_2.get_node("%TentacleTarget")))
	_check("with the lamp on, the bushes don't hide you", await _probe(-4050, true, true) == "caught")
	lamp_2.toggle()
	_check("lamp off: crawling along the bushes is safe", await _probe(-4050, true) != "caught")
	_check("lamp off: standing up in the beam is not", await _probe(-4050, false, true) == "caught")
	_check("the second beam is in reach behind the kids", _reaches(-4390, true, p2.get_node("%BeamTarget")))
	_place(-4390, true)
	await _wait(0.1)
	_check("on the way there you crawl in front of the bushes", _player.z_index > street.grave_wall.z_index)
	p2.get_node("%BeamTarget").activate()
	await _wait(6.0)
	_check("the second audience runs and drops the skull",
			State.flag("cinema_2_fled") and not _level.get_node("%Max").active and _level.get_node("%Skull").visible)

	# 6. The skull.
	_place(-4600, false)
	Input.action_release("crouch")
	await _wait(0.3)
	_check("take-the-skull prompt", str(_level._nearest_interact().get("prompt", "")) == "Take the skull")
	_interact()
	_check("you carry the skull", State.flag("has_skull") and not _level.get_node("%Skull").visible)
	await _wait(0.1)
	_check("...and you're back behind the bushes, in the beam's layer", _player.z_index < street.grave_wall.z_index)
	_check("the doctor dozed off in the dark", doctor.view_range == 0.0 and not street.clinic_lamp.enabled)
	var watchman: Node2D = _level.get_node("%Watchman")
	_check("the racket wakes the guard: he patrols the gate, his radio is dead",
			watchman.active and not _level.get_node("%Guard").active and not radio.enabled)

	# 7. Way back: switch the doctor's lamp on to wake him, trade.
	_place(-770, false)
	street.light_switch.activate()
	_check("his lamp on wakes him", State.flag("doctor_awake") and street.clinic_lamp.enabled)
	_place(-1060, false)
	for i in 60:  # his talk queues behind the watchman's lines; it counts as heard once it ends
		if _level._dialogue.has_heard("doctor_sees_skull"):
			break
		await _wait(0.5)
	_check("he notices the skull", _level._dialogue.has_heard("doctor_sees_skull"))
	_check("give-the-skull prompt", str(_level._nearest_interact().get("prompt", "")) == "Give the skull to the doctor")
	_interact()
	_check("you got the plastic skull", State.flag("has_plastic_skull") and not State.flag("has_skull"))
	_place(230, false)
	await _wait(0.3)
	_interact()
	_check("delivered at the hatch: act over, fake noted, no end screen", _level._ended and Story.brought_real[2] == false and _level._big_label.text == "")

	# 8. Switching a projector off gets you caught (last: it starts a reload).
	State.reset()
	_level.queue_free()
	await get_tree().process_frame
	_level = LEVEL.instantiate()
	add_child(_level)
	await get_tree().process_frame
	_player = _level.get_node("%Player")
	_place(-3180, true)
	await _wait(0.2)
	(_level.get_node("%Projector1") as Projector).toggle()
	_check("switching the film off: the kids see you", _level._frozen and _level._big_label.text == "CAUGHT")
	print("BONES SELFTEST DONE (%d failed)" % _fails)
	get_tree().quit()


func _check(name: String, ok: bool) -> void:
	if not ok:
		_fails += 1
	print(("PASS " if ok else "FAIL ") + name)


func _place(x: float, crouch: bool) -> void:
	if crouch:
		Input.action_press("crouch")
	else:
		Input.action_release("crouch")
	_player.global_position = Vector2(x * S, 0.0)
	_player.velocity = Vector2.ZERO


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Paused level: put the player at x and say whether they'd be "dark", "lit" (unseen) or "caught".
func _probe(x: float, crouch: bool, _expect_caught := false) -> String:
	_level.set_process(false)
	_place(x, crouch)
	for i in 3:
		await get_tree().physics_frame
	var p := _level.player_point()
	var result := "dark"
	if _level.is_point_lit(p):
		result = "caught" if _would_catch() != null else "lit"
	_place(230, false)  # somewhere safe before the level runs again
	await get_tree().physics_frame
	_level.set_process(true)
	return result


func _would_catch() -> Node2D:
	var p := _level.player_point()
	if not _level.is_point_lit(p):
		return null
	for npc in _level.npcs:
		var notice: float = npc.notice_time
		npc.notice_time = 0.0  # the rule of sight only, not how long it takes them to react
		var sees: bool = _level.npc_sees(npc, p)
		npc.notice_time = notice
		if sees:
			return npc
	return null


## The tentacle's reach from x (standing or crouched) to a target.
func _reaches(x: float, crouch: bool, target: TentacleTarget) -> bool:
	var tentacle: Node2D = _level.get_node("%Tentacle")
	var origin := Vector2(x * S, OutsideLevel.TENTACLE_CROUCH_Y if crouch else OutsideLevel.TENTACLE_Y)
	return origin.distance_to(target.global_position) <= tentacle.reach


func _interact() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	_level._unhandled_input(ev)
