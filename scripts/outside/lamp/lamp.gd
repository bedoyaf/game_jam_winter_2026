@tool
class_name Lamp
extends LightSource
## A LightSource the tentacle can switch on and off (porch lamp, desk lamp...).
## Instance scenes/lamp/lamp.tscn. The bulb only shows while the lamp is on.
## `toggled` fires when the tentacle (or toggle()) switches it; set_on() changes it quietly.

signal toggled(on: bool)

## Off = the tentacle can't use this lamp.
@export var tentacle_usable := true
## Dust motes drifting in the light while it's on (drawn under the lighting, so only lit ones show).
## Can be switched at runtime too.
@export var dust := true:
	set(v):
		dust = v
		if _dust:
			_dust.emitting = dust and all_dust and enabled
## How many motes (read at start).
@export var dust_amount := 40

## One switch for every lamp's dust at once (e.g. from a settings menu): Lamp.all_dust = false.
static var all_dust := true

@onready var _bulb: CanvasItem = %Bulb
@onready var _target: TentacleTarget = %TentacleTarget
var _dust: CPUParticles2D


func _ready() -> void:
	if Engine.is_editor_hint():
		return  # TentacleTarget is not a @tool script, its signal only exists in game
	_target.enabled = tentacle_usable
	_target.activated.connect(toggle)
	if dust_amount > 0:  # built even when `dust` is off, so it can be switched on later
		_dust = _make_dust()
		add_child(_dust)  # not owned, so never saved into the scene


func _make_dust() -> CPUParticles2D:
	var d := CPUParticles2D.new()
	d.amount = dust_amount
	d.lifetime = 7.0
	d.preprocess = 7.0  # already floating when the scene starts
	d.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	d.emission_rect_extents = Vector2(light_range * 0.3, light_range * 0.22)
	d.position = Vector2(0.0, light_range * 0.18)  # mostly in the pool of light below the bulb
	d.direction = Vector2.UP
	d.spread = 180.0
	d.gravity = Vector2(0.0, 4.0)
	d.initial_velocity_min = 8.0
	d.initial_velocity_max = 35.0
	d.scale_amount_min = 14.0
	d.scale_amount_max = 30.0
	var fade := Gradient.new()  # fades in and out over its life
	var c := Color(1.0, 0.95, 0.85)
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(c, 0.0), Color(c, 0.7), Color(c, 0.7), Color(c, 0.0)])
	d.color_ramp = fade
	return d


## Switch without emitting `toggled` (scripted changes, e.g. an NPC relighting it).
func set_on(on: bool) -> void:
	enabled = on


func toggle() -> void:
	enabled = not enabled
	AudioManager.play_sfx("objects/lamp_switch_%02d" % randi_range(1, 2), -4.0)
	toggled.emit(enabled)


func _process(delta: float) -> void:
	super(delta)
	_bulb.visible = enabled
	if _dust:
		_dust.emitting = dust and all_dust and enabled
