@tool
class_name Lamp
extends LightSource
## A LightSource the tentacle can switch on and off (porch lamp, desk lamp...).
## Instance scenes/lamp/lamp.tscn. The bulb only shows while the lamp is on.
## `toggled` fires when the tentacle (or toggle()) switches it; set_on() changes it quietly.

signal toggled(on: bool)

## Off = the tentacle can't use this lamp.
@export var tentacle_usable := true

@onready var _bulb: CanvasItem = %Bulb
@onready var _target: TentacleTarget = %TentacleTarget


func _ready() -> void:
	if Engine.is_editor_hint():
		return  # TentacleTarget is not a @tool script, its signal only exists in game
	_target.enabled = tentacle_usable
	_target.activated.connect(toggle)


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
