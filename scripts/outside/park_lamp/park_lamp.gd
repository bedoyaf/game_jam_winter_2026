@tool
class_name ParkLamp
extends Lamp
## Act 3 park lamp: the tentacle lights it with the candle's flame (only while `can_light`),
## and never puts it out. It burns for `burn_time` seconds (0 = forever), then flickers for
## `die_time` seconds and goes out. See scripts/outside/park_lamp/README.md.

## The lamp just went out by itself (burned down, or something blew it out).
signal went_out

## Seconds it burns once lit, before it starts dying. 0 = it holds.
@export var burn_time := 0.0
## Seconds of flickering before it goes out.
@export var die_time := 2.5
## Torch length below the flame (world units): tall torch or low garden torch. The torch
## sprite scales so its stick reaches exactly this far down.
@export var pole_height := 1900.0:
	set(v): pole_height = v; _apply()

## In the torch images (torch1-4, torch_extenguished): the flame's centre is at y 350 (the node's
## origin) and the stick ends at y 1430.
const TORCH_FLAME_TO_FOOT := 1430.0 - 350.0
const GROUND_SINK := 60.0  ## the stick's foot goes this far into the ground (on the edge it floats)

## Set by the level: the player holds a flame, so the tentacle can light this lamp.
var can_light := false

var _burn_left := 0.0
var _dying := 0.0

@onready var _stick: Sprite2D = %Stick  # the extinguished torch, shown while it's out


func _ready() -> void:
	super()
	_apply()
	if not Engine.is_editor_hint() and enabled:
		light(false)  # lit in the scene: start its timer


## Lights it (resets the timer). `with_sound` = the lighting click.
func light(with_sound := true) -> void:
	enabled = true
	flicker = 0.0
	_burn_left = burn_time
	_dying = 0.0
	if with_sound:
		AudioManager.play_sfx("objects/lamp_switch_%02d" % randi_range(1, 2), -4.0)


## The tentacle only lights (with a flame); it never puts a park lamp out.
func toggle() -> void:
	if enabled or not can_light:
		return
	light()
	toggled.emit(true)


## Makes it die sooner: burn `seconds` from now at most (also on later lightings).
func shorten(seconds: float) -> void:
	if burn_time > 0.0 and burn_time <= seconds:
		return
	burn_time = seconds
	if enabled and _dying <= 0.0 and (_burn_left <= 0.0 or _burn_left > seconds):
		_burn_left = seconds


## Starts its flicker now and lets it go out, even a lamp that holds (the dark taking it back).
func die() -> void:
	if enabled and _dying <= 0.0:
		_dying = die_time


## True while it flickers before going out.
func is_dying() -> bool:
	return enabled and _dying > 0.0


func _process(delta: float) -> void:
	super(delta)
	_stick.visible = not enabled  # Lamp shows the burning torch (%Bulb) while enabled
	if Engine.is_editor_hint():
		return
	_target.enabled = can_light and not enabled
	if not enabled or (burn_time <= 0.0 and _dying <= 0.0):
		return
	if _dying <= 0.0:
		_burn_left -= delta
		if _burn_left <= 0.0:
			_dying = die_time
		return
	_dying -= delta
	flicker = lerpf(0.4, 1.0, 1.0 - _dying / die_time)
	if _dying <= 0.0:
		enabled = false
		flicker = 0.0
		went_out.emit()


func _apply() -> void:
	if not is_node_ready():
		return
	var s := Vector2.ONE * ((pole_height + GROUND_SINK) / TORCH_FLAME_TO_FOOT)
	_stick.scale = s
	(%Bulb as Node2D).scale = s
