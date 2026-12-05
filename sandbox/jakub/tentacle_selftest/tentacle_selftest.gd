extends Node2D
## Headless check of the tentacle: it creeps out slowly, tugs, and only then activates;
## disabling it mid-reach pulls it back without activating; in level_book walking disables it;
## the street lamp can be switched by the tentacle.
## Run: godot --headless --path . res://sandbox/jakub/tentacle_selftest/tentacle_selftest.tscn
## Add --shot=<folder> (windowed, not headless) to save frames of the reach as PNGs.

const TentacleScene := preload("res://scenes/outside/tentacle/tentacle.tscn")
const TargetScene := preload("res://scenes/outside/tentacle/tentacle_target.tscn")
const LEVEL := preload("res://scenes/outside/level_book/level_book.tscn")

var _hits := 0


func _ready() -> void:
	var shot_dir := ""
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg.begins_with("--shot="):
			shot_dir = arg.substr(7)
	var tentacle: Node2D = TentacleScene.instantiate()
	tentacle.position = Vector2(200, 500)
	tentacle.reach = 900.0
	tentacle.wave_amplitude = 30.0
	add_child(tentacle)
	tentacle.get_node("%Line").width = 40.0
	tentacle._base_width = 40.0
	var target: TentacleTarget = TargetScene.instantiate()
	target.position = Vector2(900, 250)
	add_child(target)
	target.activated.connect(func() -> void: _hits += 1)

	# 1. Full use: nothing happens during the creep, the target fires on the tug.
	tentacle._hovered = target
	tentacle._fire()
	await _wait(0.5)
	_check("still creeping out after 0.5 s (no instant hit)", _hits == 0 and tentacle._length < 0.9)
	if not shot_dir.is_empty():
		await _shots(tentacle, shot_dir)
	await _wait(1.0)
	_check("target activated after the reach + tug", _hits == 1)
	await _wait(0.6)
	_check("tentacle back home afterwards", not tentacle.is_busy())

	# 2. Disabled mid-reach (the player starts walking): pulls back, nothing activates.
	tentacle._hovered = target
	tentacle._fire()
	await _wait(0.5)
	tentacle.enabled = false
	await _wait(1.0)
	_check("walking mid-reach cancels it (no activation)", _hits == 1 and not tentacle.is_busy())
	tentacle._hovered = target
	tentacle._fire()
	_check("can't fire while disabled", not tentacle.is_busy())

	# 3. level_book: disabled while the player moves, enabled when standing still.
	var level := LEVEL.instantiate()
	add_child(level)
	await _wait(0.3)
	var lt: Node2D = level.get_node("%Tentacle")
	_check("level: usable while standing still", lt.enabled)
	Input.action_press("move_right")
	await _wait(0.3)
	_check("level: disabled while walking", not lt.enabled)
	Input.action_release("move_right")
	await _wait(0.4)
	_check("level: usable again after stopping", lt.enabled)

	# 4. Street lamp: the tentacle can reach it from the street and switch it off and on.
	var street_lamp: Lamp = level.get_node("Street/StreetLamp")
	var lamp_target: TentacleTarget = street_lamp.get_node("%TentacleTarget")
	var player: CharacterBody2D = level.get_node("%Player")
	player.global_position.x = street_lamp.global_position.x + 1500.0
	await _wait(0.1)
	_check("street lamp reachable from the street", lt.can_reach(lamp_target))
	var was_on := street_lamp.enabled
	lamp_target.activate()
	await _wait(0.1)
	_check("tentacle switches the street lamp off", was_on and not street_lamp.enabled and not street_lamp.get_node("%Bulb").visible)
	lamp_target.activate()
	await _wait(0.1)
	_check("...and back on", street_lamp.enabled)

	print("TENTACLE SELFTEST DONE")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shots(tentacle: Node2D, dir: String) -> void:
	# Restart and grab a frame every 0.15 s through the whole move.
	await _wait(1.6)
	tentacle._fire()
	for i in 12:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/tentacle_%02d.png" % [dir, i])
		await _wait(0.15)


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
