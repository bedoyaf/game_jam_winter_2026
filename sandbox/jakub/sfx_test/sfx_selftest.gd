extends Node
## Headless check that level_book's sounds fire (walk, crouch, lamp, surface switch)
## and that the old man stops watching the street once you've been inside.
## Run: godot --headless --path . res://sandbox/jakub/sfx_test/sfx_selftest.tscn

const LEVEL := preload("res://scenes/outside/level_book/level_book.tscn")
const State := preload("res://scripts/outside/level_book/level_book_state.gd")

var _played: Array[String] = []
var _frames_seen: Array[String] = []
var _step_frames: Array[String] = []  # sprite frame shown when a footstep started
var _sprite: Sprite2D
var _last_sfx := -1
var _step_pending := false
var _player: CharacterBody2D
var _puff_was := {}  # emitter -> was emitting last frame
var _puffs := 0  # puffs started
var _puff_ahead := true  # every puff started ahead of the player (walking right)
var _puff_log: Array[Vector2] = []  # (clumps, max speed) of each puff started


func _ready() -> void:
	var level := LEVEL.instantiate()
	add_child(level)
	await get_tree().process_frame
	var player: CharacterBody2D = level.get_node("%Player")
	_sprite = player.get_node("Sprite2D")
	_player = player
	_check("starts on snow", player.footstep_surface == "snow")
	Input.action_press("move_right")
	await _collect(1.5)
	var steps := _step_frames.size()
	_check("a snow puff on every footstep (%d puffs, %d steps)" % [_puffs, steps], steps > 0 and absi(_puffs - steps) <= 1)
	_check("puffs come from the front foot, thrown back", _puff_ahead)
	Input.action_release("move_right")
	await _collect(0.8)
	_check("no snow puffs when standing still", not _any_puff())
	_check("snow footsteps play while walking", _any("footsteps/snow_"))
	_check("run cycle plays while walking (6+ of 8 frames seen)",
			_frames_seen.filter(func(f: String) -> bool: return "running" in f).size() >= 6)
	_check("footsteps land on run frames 1 or 5", not _step_frames.is_empty() and _step_frames.all(
			func(f: String) -> bool: return f.ends_with("running1.png") or f.ends_with("running5.png")))
	print("  step frames: ", _step_frames)
	var standing: Vector2 = _puff_log[0] if not _puff_log.is_empty() else Vector2.ZERO
	Input.action_press("crouch")
	await _collect(0.3)
	_check("cloth plays on crouch", _any("player/cloth_"))
	var crouch_from := _puff_log.size()
	_frames_seen.clear()
	Input.action_press("move_right")
	await _collect(2.0)
	var walk_seen := _frames_seen.map(func(f: String) -> String: return f.get_file())
	print("  crouch walk frames: ", walk_seen)
	_check("crouch walk plays every frame of crouch_frames", player.crouch_frames.all(
			func(t: Texture2D) -> bool: return walk_seen.has(t.resource_path.get_file())))
	_check("crouch art isn't squashed", is_equal_approx(_sprite.scale.y, _sprite.scale.x))
	Input.action_release("move_right")
	await _collect(0.5)
	_frames_seen.clear()
	await _collect(3.0)
	var still_seen := _frames_seen.map(func(f: String) -> String: return f.get_file())
	print("  crouched still frames: ", still_seen)
	_check("crouched still breathes on frames 1 and 5", still_seen.size() == 2
			and still_seen.has("player_right_crouch1.png") and still_seen.has("player_right_crouch5.png"))
	Input.action_release("crouch")
	var crouched := _puff_log.slice(crouch_from)
	print("  puffs standing ", standing, " crouched ", crouched)
	_check("crouched steps kick smaller, slower puffs", not crouched.is_empty() and crouched.all(
			func(c: Vector2) -> bool: return c.x < standing.x * 0.5 and c.y < standing.y * 0.5))
	await _collect(0.8)
	var lamp: Lamp = _find_lamp(level)
	_check("found a lamp", lamp != null)
	if lamp:
		lamp.toggle()
		await _collect(0.1)
		_check("lamp click plays", _any("objects/lamp_switch_"))
	var window_man: Node2D = level.get_node("%WindowMan")
	_check("old man's window routine runs before you go in", not window_man.is_idle())
	level.call("_teleport", "front")
	await get_tree().create_timer(0.8).timeout
	_check("indoors uses wood (front door, in the hallway)", player.footstep_surface == "wood")
	var before := _puffs
	Input.action_press("move_right")
	await _collect(0.8)
	_check("no snow puffs indoors (wood)", _puffs == before)
	Input.action_release("move_right")
	_check("old man stops watching once you're inside", window_man.is_idle() and not window_man.active and State.flag("entered_house"))
	level.call("_teleport", "porch")
	await get_tree().create_timer(0.8).timeout
	_check("...and stays gone after you leave", window_man.is_idle() and not window_man.active and player.footstep_surface == "snow")
	print("SFX SELFTEST DONE")
	get_tree().quit()


func _collect(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		if _sprite and not _frames_seen.has(_sprite.texture.resource_path):
			_frames_seen.append(_sprite.texture.resource_path)
		# A footstep starts in _physics_process; the sprite shows its frame on the next _process.
		if _step_pending:
			_step_frames.append(_sprite.texture.resource_path.get_file())
			_step_pending = false
		if _player:
			for puff in _player.get_children():
				if puff is CPUParticles2D:
					if puff.emitting and not _puff_was.get(puff, false):
						_puffs += 1
						_puff_log.append(Vector2(puff.amount, puff.initial_velocity_max))
						_puff_ahead = _puff_ahead and puff.position.x > 0.0 and puff.direction.x < 0.0
					_puff_was[puff] = puff.emitting
		if AudioManager._next_sfx != _last_sfx:
			var started: AudioStreamPlayer = AudioManager._sfx_pool[AudioManager._next_sfx - 1]
			_step_pending = _last_sfx != -1 and "footsteps/" in started.stream.resource_path
			_last_sfx = AudioManager._next_sfx
		for p in AudioManager._sfx_pool:
			if p.playing and p.stream and not _played.has(p.stream.resource_path):
				_played.append(p.stream.resource_path)


func _any_puff() -> bool:
	for puff in _player.get_children():
		if puff is CPUParticles2D and puff.emitting:
			return true
	return false


func _any(part: String) -> bool:
	for s in _played:
		if part in s:
			return true
	return false


func _find_lamp(n: Node) -> Lamp:
	if n is Lamp:
		return n
	for c in n.get_children():
		var l := _find_lamp(c)
		if l:
			return l
	return null


func _check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
