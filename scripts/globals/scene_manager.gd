extends CanvasLayer
## Global scene manager with a fade to black. Register as autoload named "SceneManager".
##
## Usage:
##   SceneManager.change_scene("main_menu")               # res://scenes/main_menu.tscn
##   SceneManager.change_scene("levels/level_1")          # subfolders work
##   SceneManager.change_scene("res://some/other.tscn")   # full path also works
##   SceneManager.reload_scene()                          # restart current level

const SCENES_DIR := "res://scenes/"
const HOLD_FRAMES := 3  ## frames the screen stays black after the new scene appears
const HOLD_TIME := 0.1  ## then this many seconds more, before fading in

var _fade: ColorRect
var _busy := false


func _ready() -> void:
	layer = 100  # draw above everything
	process_mode = Node.PROCESS_MODE_ALWAYS  # works even while paused
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func change_scene(scene: String, fade_time := 0.3) -> void:
	if _busy:
		return
	_busy = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP  # block clicks during the fade

	await _fade_to(1.0, fade_time)

	var path := scene if scene.begins_with("res://") else SCENES_DIR + scene + ".tscn"
	get_tree().paused = false
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("SceneManager: could not load '%s' (error %d)" % [path, err])
	else:
		await get_tree().scene_changed

	# Stay black for a few frames: the first ones of a new scene are slow (loading, shaders)
	# and still settling (camera, lights). Fading during them made the switch blink.
	for i in HOLD_FRAMES:
		await get_tree().process_frame
	await get_tree().create_timer(HOLD_TIME, true, false, true).timeout
	await _fade_to(0.0, fade_time)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func reload_scene(fade_time := 0.3) -> void:
	change_scene(get_tree().current_scene.scene_file_path, fade_time)


func _fade_to(alpha: float, time: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", alpha, time)
	await t.finished
