extends Node
## Saves a screenshot of level_book at a spawn, for checking layout without opening the editor.
## Run windowed: godot --path . res://sandbox/jakub/level_shot/level_shot.tscn -- --shot=<file.png> [--spawn=start] [--wait=1.5]
## The player is frozen, so nobody catches them while waiting.
## --scene=res://other.tscn shoots any other scene instead (no spawn/freeze).
## --call=_take_book calls that level method after spawning (to trigger an event before the shot).
## --walk holds move_right instead of freezing the player (to see walking, footsteps, snow).
## --crouch holds crouch (also unfrozen; combine with --walk for the crouch walk).

const LEVEL := preload("res://scenes/outside/level_book/level_book.tscn")


func _ready() -> void:
	var out := ""
	var spawn := "start"
	var wait := 1.5
	var scene := ""
	var call := ""
	var walk := false
	var crouch := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			out = arg.substr(7)
		elif arg.begins_with("--spawn="):
			spawn = arg.substr(8)
		elif arg == "--walk":
			walk = true
		elif arg == "--crouch":
			crouch = true
		elif arg.begins_with("--call="):
			call = arg.substr(7)
		elif arg.begins_with("--scene="):
			scene = arg.substr(8)
		elif arg.begins_with("--wait="):
			wait = float(arg.substr(7))
	var level := (load(scene) as PackedScene).instantiate() if not scene.is_empty() else LEVEL.instantiate()
	add_child(level)
	await get_tree().process_frame
	if scene.is_empty():
		level.call("_spawn_at", spawn)
		if crouch:
			Input.action_press("crouch")
		if walk:
			Input.action_press("move_right")
		elif not crouch:
			level.call("_freeze")
		if not call.is_empty():
			level.call(call)
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	if not out.is_empty():
		get_viewport().get_texture().get_image().save_png(out)
		print("saved ", out)
	get_tree().quit()
