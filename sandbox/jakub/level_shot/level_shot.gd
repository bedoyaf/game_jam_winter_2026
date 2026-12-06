extends Node
## Saves a screenshot of level_book at a spawn, for checking layout without opening the editor.
## Run windowed: godot --path . res://sandbox/jakub/level_shot/level_shot.tscn -- --shot=<file.png> [--spawn=start] [--wait=1.5]
## The player is frozen, so nobody catches them while waiting.
## --scene=res://other.tscn shoots any other scene instead (no spawn/freeze).
## --call=_take_book calls that level method after spawning (to trigger an event before the shot).
## --walk holds move_right instead of freezing the player (to see walking, footsteps, snow).
## --walk_left holds move_left instead (e.g. to walk into the act 2 graveyard end).
## --crouch holds crouch (also unfrozen; combine with --walk for the crouch walk).
## --level=res://scenes/outside/level_bones/level_bones.tscn shoots another act level (spawns work the same).
## --x=-1085 moves the player to that x (prototype px) after spawning.
## --flag=cinema_2_fled sets a story flag before the level loads (repeatable), to shoot later states.

const LEVEL := preload("res://scenes/outside/level_book/level_book.tscn")
const State := preload("res://scripts/outside/level_book/level_book_state.gd")


func _ready() -> void:
	var out := ""
	var spawn := "start"
	var wait := 1.5
	var scene := ""
	var call := ""
	var walk := false
	var walk_left := false
	var crouch := false
	var level_path := ""
	var x := NAN
	var flags: Array[String] = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			out = arg.substr(7)
		elif arg.begins_with("--spawn="):
			spawn = arg.substr(8)
		elif arg == "--walk":
			walk = true
		elif arg == "--walk_left":
			walk_left = true
		elif arg == "--crouch":
			crouch = true
		elif arg.begins_with("--level="):
			level_path = arg.substr(8)
		elif arg.begins_with("--flag="):
			flags.append(arg.substr(7))
		elif arg.begins_with("--x="):
			x = float(arg.substr(4)) * 990.0 / 56.0
		elif arg.begins_with("--call="):
			call = arg.substr(7)
		elif arg.begins_with("--scene="):
			scene = arg.substr(8)
		elif arg.begins_with("--wait="):
			wait = float(arg.substr(7))
	var packed: PackedScene = load(scene) if not scene.is_empty() else (load(level_path) if not level_path.is_empty() else LEVEL)
	if not flags.is_empty():
		State.reset()
		State.level = packed.resource_path  # so the level keeps these flags
		for f in flags:
			State.set_flag(f)
	var level := packed.instantiate()
	add_child(level)
	await get_tree().process_frame
	if scene.is_empty():
		level.call("_spawn_at", spawn)
		if not is_nan(x):
			level.get_node("%Player").global_position.x = x
			level.get_node("%Player").get_node("Camera2D").reset_smoothing()
		if crouch:
			Input.action_press("crouch")
		if walk:
			Input.action_press("move_right")
		elif walk_left:
			Input.action_press("move_left")
		elif not crouch:
			level.call("_freeze")
		if not call.is_empty():
			level.call(call)
	await get_tree().create_timer(wait).timeout
	if scene.is_empty():
		print("player x ", level.get_node("%Player").global_position.x)
	await RenderingServer.frame_post_draw
	if not out.is_empty():
		get_viewport().get_texture().get_image().save_png(out)
		print("saved ", out)
	get_tree().quit()
