@tool
class_name Cutscene
extends Node2D
## Film studio: the root of a cutscene scene. See scripts/outside/cutscenes/README.md.
## - Timeline: the AnimationPlayer `timeline` plays `animation` on start. Key anything in it:
##   actors (position, facing), CutsceneShot (priority = cuts, position = pan, zoom), this node's
##   darkness / fade / letterbox, a CutsceneTentacle (length, goal, carrying), and method tracks
##   calling say(), clear_text(), sfx(), music(), shake(), end().
## - Camera: a CutsceneCamera films the live CutsceneShot.
## - When the animation ends (or the player skips with `skip_action`), goes to `next_scene`.

signal finished

## The timeline (an AnimationPlayer in this scene).
@export var timeline: AnimationPlayer
## Animation the timeline plays on start.
@export var animation := &"main"
@export var autoplay := true
## Where to go afterwards: a SceneManager name ("outside/level_book/level_book") or a res:// path.
## Empty = stay on the last frame.
@export var next_scene := ""
## Music (name under content/music/) that starts with the cutscene. Empty = keep what's playing.
## A music() key on the timeline can still change it later.
@export var music_track := ""
@export var skippable := true
@export var skip_action := &"interact"

@export_group("Darkness")
## The scene's Lighting node (outside_lighting.gd). Darkness values are written to its material,
## so they show in the editor too.
@export var lighting: CanvasItem:
	set(v): lighting = v; _apply_light()
## Light everywhere: 0 = pitch black, 1 = no darkness at all.
@export_range(0.0, 1.0, 0.005) var ambient := 0.14:
	set(v): ambient = v; _apply_light()
## Overall brightness of everything lit.
@export_range(0.0, 4.0, 0.01) var exposure := 1.4:
	set(v): exposure = v; _apply_light()
## Sky brightness at the top of the screen and at the horizon.
@export_range(0.0, 1.0, 0.005) var sky_top := 0.01:
	set(v): sky_top = v; _apply_light()
@export_range(0.0, 1.0, 0.005) var sky_horizon := 0.06:
	set(v): sky_horizon = v; _apply_light()

@export_group("Screen")
## Fade to `fade_color`: 0 = clear, 1 = fully covered. Key it for fade in / out.
@export_range(0.0, 1.0, 0.01) var fade := 0.0
@export var fade_color := Color.BLACK
## Cinema bars: 0 = none, 1 = fully in. Bar height is `letterbox_size` of the screen each.
@export_range(0.0, 1.0, 0.01) var letterbox := 0.0
@export_range(0.0, 0.4, 0.005) var letterbox_size := 0.11
@export var subtitle_size := 44
@export var subtitle_color := Color(0.95, 0.95, 0.92)

var _layer: CanvasLayer
var _fade_rect: ColorRect
var _bars: Array[ColorRect] = []
var _subtitle: Label
var _text_left := 0.0
var _ended := false
var _sounds: Array[AudioStreamPlayer] = []  ## started by sfx(), faded out in end()


func _ready() -> void:
	_apply_light()
	if Engine.is_editor_hint():
		return
	_build_screen()
	if not music_track.is_empty():
		music(music_track)
	add_child(preload("res://scenes/ui/pause_menu.tscn").instantiate())  # Esc: Resume / Settings / Main Menu  # jakub
	if timeline:
		timeline.animation_finished.connect(func(_n: StringName) -> void: end())
		if autoplay and timeline.has_animation(animation):
			timeline.play(animation)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _layer == null:
		return
	var size := get_viewport().get_visible_rect().size
	_fade_rect.color = Color(fade_color, fade_color.a * fade)
	var h := size.y * letterbox_size * letterbox
	_bars[0].position = Vector2.ZERO
	_bars[0].size = Vector2(size.x, h)
	_bars[1].position = Vector2(0.0, size.y - h)
	_bars[1].size = Vector2(size.x, h)
	_subtitle.position = Vector2(size.x * 0.1, size.y * (1.0 - maxf(letterbox_size * letterbox, 0.04)) - _subtitle.size.y - 12.0)
	_subtitle.size.x = size.x * 0.8
	if _text_left > 0.0:
		_text_left -= delta
		if _text_left <= 0.0:
			_subtitle.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not skippable or _ended:
		return
	if InputMap.has_action(skip_action) and event.is_action_pressed(skip_action):
		get_viewport().set_input_as_handled()
		end()


# ---------------------------------------------------------------- for method tracks

## Show a subtitle. seconds <= 0: about 0.06 s per letter (at least 2 s). Speaker is put in front.
func say(text: String, speaker := "", seconds := 0.0) -> void:
	if _subtitle == null:
		return
	_subtitle.text = (speaker + ": " if speaker != "" else "") + text
	_text_left = seconds if seconds > 0.0 else maxf(2.0, text.length() * 0.06)


func clear_text() -> void:
	if _subtitle:
		_subtitle.text = ""
	_text_left = 0.0


## A sound by name (content/sfx/..., see AudioManager). Still playing when the cutscene ends (or is
## skipped)? It fades out with the scene, so a long sound doesn't run on into the next one.
func sfx(sound: String, volume_db := 0.0) -> void:
	var p := AudioManager.play_sfx(sound, volume_db)
	if p:
		_sounds.append(p)


## Music by name (content/music/...).
func music(track: String) -> void:
	AudioManager.play_music(track)


## Shake the camera: strength in world units, over about `time` seconds.
func shake(strength := 120.0, time := 0.6) -> void:
	var cam := get_viewport().get_camera_2d() as CutsceneCamera
	if cam:
		cam.shake(strength, time)


## Finish now: emits `finished` and goes to `next_scene` (if set). Also called when the timeline ends.
func end() -> void:
	if _ended:
		return
	_ended = true
	for p in _sounds:
		if is_instance_valid(p) and p.playing:
			# The player belongs to AudioManager, so its own tween outlives this scene.
			var tw := p.create_tween()
			tw.tween_property(p, "volume_db", -60.0, 0.6)
			tw.tween_callback(p.stop)
	_sounds.clear()
	finished.emit()
	if next_scene != "":
		SceneManager.change_scene(next_scene)


# ---------------------------------------------------------------- internals

func _apply_light() -> void:
	if lighting == null or not (lighting.material is ShaderMaterial):
		return
	var mat := lighting.material as ShaderMaterial
	mat.set_shader_parameter("ambient", ambient)
	mat.set_shader_parameter("exposure", exposure)
	mat.set_shader_parameter("sky_top", sky_top)
	mat.set_shader_parameter("sky_horizon", sky_horizon)


func _build_screen() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 50
	add_child(_layer)  # built in game, never saved into the scene
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(bar)
		_bars.append(bar)
	_subtitle = Label.new()
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.add_theme_font_size_override("font_size", subtitle_size)
	_subtitle.add_theme_color_override("font_color", subtitle_color)
	_subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	_subtitle.add_theme_constant_override("outline_size", 10)
	_layer.add_child(_subtitle)
	_fade_rect = ColorRect.new()  # last, so the fade covers the subtitles too
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_fade_rect)
