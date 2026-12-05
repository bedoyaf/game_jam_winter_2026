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


func _ready() -> void:
	var level := LEVEL.instantiate()
	add_child(level)
	await get_tree().process_frame
	var player: CharacterBody2D = level.get_node("%Player")
	_sprite = player.get_node("Sprite2D")
	_check("starts on snow", player.footstep_surface == "snow")
	Input.action_press("move_right")
	await _collect(1.5)
	Input.action_release("move_right")
	_check("snow footsteps play while walking", _any("footsteps/snow_"))
	_check("run cycle plays while walking (6+ of 8 frames seen)",
			_frames_seen.filter(func(f: String) -> bool: return "running" in f).size() >= 6)
	_check("footsteps land on run frames 1 or 5", not _step_frames.is_empty() and _step_frames.all(
			func(f: String) -> bool: return f.ends_with("running1.png") or f.ends_with("running5.png")))
	print("  step frames: ", _step_frames)
	Input.action_press("crouch")
	await _collect(0.3)
	Input.action_release("crouch")
	_check("cloth plays on crouch", _any("player/cloth_"))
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
		if AudioManager._next_sfx != _last_sfx:
			var started: AudioStreamPlayer = AudioManager._sfx_pool[AudioManager._next_sfx - 1]
			_step_pending = _last_sfx != -1 and "footsteps/" in started.stream.resource_path
			_last_sfx = AudioManager._next_sfx
		for p in AudioManager._sfx_pool:
			if p.playing and p.stream and not _played.has(p.stream.resource_path):
				_played.append(p.stream.resource_path)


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
