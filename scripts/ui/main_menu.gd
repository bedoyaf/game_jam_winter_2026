extends Node2D
## Main menu: "She will be ok..." over the town at night (the Street prefab under the outside
## lighting, falling snow, a street lamp that sputters now and then, ambient sounds).
## A button never acts on its own: pressing it (mouse, keyboard or pad) makes the shadow tentacle
## creep in from off-screen, grab the button, and the button's action runs on the tug.
## See scripts/ui/README.md.

const Story := preload("res://scripts/story/story_state.gd")  # martin
const Tentacle := preload("res://scripts/outside/tentacle/tentacle.gd")

@export var game_scene := ""
@export var menu_music := ""
## The lamp that sputters (a street lamp in the camera's view).
@export var flicker_lamp_path := NodePath("Street/StreetLamp")
## Seconds between the lamp's sputters (random in this range).
@export var flicker_gap := Vector2(2.5, 7.0)
## Quiet shoggoth sounds every this many seconds (random in this range).
@export var whisper_gap := Vector2(12.0, 25.0)
## How far outside the screen (px) the tentacle starts.
@export var tentacle_margin := 80.0

var _actions := {}  # TentacleTarget -> Callable
var _lamp: LightSource
var _flicker_wait := 1.5
var _whisper_wait := 6.0
var _slither: AudioStreamPlayer  # the tentacle's sound while it reaches

@onready var _tentacle: Tentacle = %Tentacle


func _ready() -> void:
	# The street's foreground bushes go on a layer above the tentacle (but under the buttons), so the
	# tentacle creeps in from behind them.
	for fg: Node in get_tree().get_nodes_in_group("outdoor_foreground"):
		fg.reparent.call_deferred(%ForegroundLayer, false)
	_bind(%Play, _on_play)
	_bind(%Settings, %SettingsPanel.show)
	_bind(%Quit, get_tree().quit)
	%Quit.visible = not OS.has_feature("web")
	%Play.grab_focus()
	_lamp = get_node_or_null(flicker_lamp_path) as LightSource
	if menu_music != "":
		AudioManager.play_music(menu_music)


func _process(delta: float) -> void:
	_flicker_wait -= delta
	if _flicker_wait <= 0.0 and _lamp:
		_flicker_wait = randf_range(flicker_gap.x, flicker_gap.y)
		_sputter()
	_whisper_wait -= delta
	if _whisper_wait <= 0.0:
		_whisper_wait = randf_range(whisper_gap.x, whisper_gap.y)
		AudioManager.play_sfx(["shoggoth/whispers_slow", "shoggoth/breathing"].pick_random(), -14.0)


## Pressing `button` sends the tentacle to its TentacleTarget child; `action` runs on the tug.
func _bind(button: Button, action: Callable) -> void:
	var target: TentacleTarget = button.get_node("Target")
	_actions[target] = action
	target.activated.connect(_on_tugged.bind(button, target))
	button.pressed.connect(_reach.bind(button, target))


func _reach(button: Button, target: TentacleTarget) -> void:
	if _tentacle.is_busy():
		return
	target.position = Vector2(button.size.x * randf_range(0.3, 0.7), button.size.y * 0.5)
	_tentacle.position = _offscreen_start(target.global_position)
	if _tentacle.reach_to(target):
		_slither = AudioManager.play_sfx("shoggoth/slither", -6.0)


## A point just outside the screen: below, left or right of the button, so it creeps in from there.
func _offscreen_start(goal: Vector2) -> Vector2:
	var size := get_viewport().get_visible_rect().size
	match randi() % 3:
		0:
			return Vector2(goal.x + randf_range(-500.0, 500.0), size.y + tentacle_margin)
		1:
			return Vector2(-tentacle_margin, minf(goal.y + randf_range(150.0, 400.0), size.y))
		_:
			return Vector2(size.x + tentacle_margin, minf(goal.y + randf_range(150.0, 400.0), size.y))


func _on_tugged(button: Button, target: TentacleTarget) -> void:
	AudioManager.play_sfx("ui/click")
	_fade_slither()
	var tween := create_tween()
	button.pivot_offset = button.size * 0.5
	tween.tween_property(button, "scale", Vector2(0.92, 0.92), 0.06)
	tween.tween_property(button, "scale", Vector2.ONE, 0.12)
	(_actions[target] as Callable).call()


## The slither fades out while the tentacle whips back (and the screen fades on Play), so it doesn't
## run on into the next scene. The tween lives on AudioManager, which outlives this menu.
func _fade_slither() -> void:
	if _slither == null or not _slither.playing:
		return
	var p := _slither
	_slither = null
	var fade := AudioManager.create_tween()
	fade.tween_property(p, "volume_db", -60.0, 0.3)  # SceneManager's fade to black
	fade.tween_callback(p.stop)


## A short burst of the lamp cutting out and back in.
func _sputter() -> void:
	for i in randi_range(2, 6):
		_lamp.enabled = false
		await get_tree().create_timer(randf_range(0.04, 0.14)).timeout
		if not is_instance_valid(_lamp):
			return
		_lamp.enabled = true
		await get_tree().create_timer(randf_range(0.04, 0.25)).timeout
		if not is_instance_valid(_lamp):
			return


func _on_play() -> void:  # martin
	Story.reset()  # a new game: meeting 1, nothing brought yet
	if game_scene != "":  # e.g. the intro cutscene, which then goes to the basement
		SceneManager.change_scene(game_scene)
		return
	Story.go_to_basement()
