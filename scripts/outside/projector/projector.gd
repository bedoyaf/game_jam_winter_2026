@tool
class_name Projector
extends Node2D
## A film projector throwing a beam onto a screen (act 2's graveyard cinema).
## The tentacle can switch it off and on (the box), or reach into the beam just in front of the
## lens: that throws a writhing tentacle shadow toward the screen. See scripts/outside/projector/README.md.

const HINT_SPIN_TIME := 8.0  ## seconds per turn of the beam hint (the spiral)
const HINT_FADE_TIME := 2.0  ## seconds for the hint to fade in (and again to fade out)

## Switched by the tentacle (or toggle()).
signal toggled(on: bool)
## The tentacle reached into the beam while the projector was on.
signal shadow_cast

## Lens position for a projector facing right (mirrored when facing left), world units from the feet.
const LENS := Vector2(300.0, -920.0)
## How far in front of the lens the tentacle reaches into the beam.
const BEAM_REACH := 1060.0

## 1 = the beam points right, -1 = left.
@export_range(-1, 1, 2) var facing := -1:
	set(v): facing = v; _apply()
## Distance from the lens to the screen (world units).
@export var throw := 8000.0:
	set(v): throw = v; _apply()
## Seconds the shadow writhes on the screen.
@export var shadow_time := 2.5
## Art for the shadow, drawn for a projector facing right (left end at the beam). It is uncovered
## from the beam toward the screen as it grows, never squashed. Empty = the code-drawn tentacle.
@export var shadow_texture: Texture2D
## Height of shadow_texture, world units. 0 = from the art's proportions over the full beam.
@export var shadow_height := 0.0
## Size of the shadow across the beam: 1 = the art's own proportions, 0.5 = half as tall.
@export_range(0.1, 2.0, 0.05) var shadow_scale := 0.5
## Loop played at the projector while it runs (content/sfx/...). Empty = silent.
@export var running_sound := "objects/projector_running"
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var running_db := -6.0
## How far away (world units) you still hear it running; it fades with distance.
@export var sound_range := 15000.0

## Read it; change it with set_on() or toggle().
var on := true

var _shadow_left := 0.0
var _hum: AudioStreamPlayer2D  # the running loop, in game only

@onready var _beam: LightSource = %Beam
@onready var _art: Node2D = %Art  ## placeholder look, drawn facing right; swap its children for sprites
@onready var _screen: Node2D = %Screen
@onready var _switch: TentacleTarget = %Switch
@onready var _beam_target: TentacleTarget = %BeamTarget
@onready var _beam_hint: CanvasItem = $BeamTarget/Hint  ## the spiral: "the tentacle can do something here"
@onready var _shadow: Node2D = %Shadow


func _ready() -> void:
	_apply()
	if Engine.is_editor_hint():
		return  # TentacleTarget is not a @tool script, its signals only exist in game
	_switch.activated.connect(toggle)
	_beam_target.activated.connect(_on_beam_touched)
	_shadow.draw.connect(_draw_shadow)
	_build_hum()
	set_on(on)
	var spin := create_tween().set_loops()  # the hint turns slowly
	spin.tween_property(_beam_hint, "rotation", TAU, HINT_SPIN_TIME).from(0.0)
	var peak := _beam_hint.modulate.a  # its opacity in the scene is the brightest it gets
	var pulse := create_tween().set_loops()  # ...and it slowly fades in and out while turning
	pulse.tween_property(_beam_hint, "modulate:a", peak, HINT_FADE_TIME).from(0.0).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_beam_hint, "modulate:a", 0.0, HINT_FADE_TIME).set_trans(Tween.TRANS_SINE)


## Switch quietly (no `toggled`), e.g. from a level script.
func set_on(value: bool) -> void:
	on = value
	_beam.enabled = on
	_beam_target.enabled = on
	_beam_hint.visible = on  # the beam can only be touched while it shines
	if _hum:
		if on and not _hum.playing:
			_hum.play()
		elif not on:
			_hum.stop()


func toggle() -> void:
	set_on(not on)
	AudioManager.play_sfx("objects/lamp_switch_%02d" % randi_range(1, 2), -4.0)
	toggled.emit(on)


## Where the shadow lands: the middle of the screen, in this node's space.
func screen_point() -> Vector2:
	return Vector2(_screen.position.x, LENS.y)


func _on_beam_touched() -> void:
	if not on:
		return
	_shadow_left = shadow_time
	shadow_cast.emit()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _shadow_left <= 0.0:
		return
	_shadow_left -= delta
	_shadow.queue_redraw()


func _apply() -> void:
	if not is_node_ready():
		return
	var lens := Vector2(LENS.x * facing, LENS.y)
	_art.scale.x = facing
	_beam.position = lens
	_beam.rotation = -PI * 0.5 * facing  # spot lights point down: -90° aims right
	_beam.light_range = throw + 300.0
	_screen.position = Vector2(lens.x + facing * throw, 0.0)
	_beam_target.position = lens + Vector2(facing * BEAM_REACH, 0.0)


## A tentacle silhouette growing from the beam to the screen (drawn above the lighting).
func _draw_shadow() -> void:
	if _shadow_left <= 0.0:
		return
	var a := _beam_target.position
	var b := screen_point()
	var t := Time.get_ticks_msec() / 1000.0
	var grow := clampf((shadow_time - _shadow_left) / 0.6, 0.0, 1.0)  # reaches the screen in 0.6 s
	var c := Color(0.0, 0.0, 0.0, 0.9 * clampf(_shadow_left / 0.5, 0.0, 1.0))  # fades out at the end
	if shadow_texture:
		var used := _shadow_used(shadow_texture)
		var full := absf(b.x - a.x)
		var h := (shadow_height if shadow_height > 0.0 else full * used.size.y / used.size.x) * shadow_scale
		var bob := sin(t * 3.0) * h * 0.04  # a slow writhe
		_shadow.draw_set_transform(a + Vector2(0.0, bob), 0.0, Vector2(facing, 1.0))
		var src := Rect2(used.position, Vector2(used.size.x * grow, used.size.y))
		_shadow.draw_texture_rect_region(shadow_texture, Rect2(0.0, -h * 0.5, full * grow, h), src, Color(1, 1, 1, c.a))
		_shadow.draw_set_transform(Vector2.ZERO)
		return
	const N := 24
	var prev := a
	for i in range(1, N + 1):
		var u := float(i) / N * grow
		var p := a.lerp(b, u)
		p.y += sin(u * 9.0 - t * 7.0) * (100.0 + 500.0 * u)
		var width := 80.0 + 700.0 * u
		_shadow.draw_line(prev, p, c, width)
		_shadow.draw_circle(p, width * 0.5, c)
		prev = p


## The running loop: positional, at the lens, restarted when it ends (the file needn't be set to loop).
func _build_hum() -> void:
	var path := "res://content/sfx/%s" % running_sound
	var stream: AudioStream = null
	for ext in [".wav", ".ogg"]:
		if running_sound != "" and ResourceLoader.exists(path + ext):
			stream = load(path + ext)
			break
	if stream == null:
		return
	_hum = AudioStreamPlayer2D.new()
	_hum.stream = stream
	_hum.volume_db = running_db
	_hum.max_distance = sound_range
	_hum.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	_hum.position = Vector2(LENS.x * facing, LENS.y)
	_hum.finished.connect(func() -> void:
		if on:
			_hum.play())
	add_child(_hum)


static var _used_rects := {}

## The drawn part of the shadow art (its transparent margins cut off), looked up once per texture.
static func _shadow_used(tex: Texture2D) -> Rect2:
	if not _used_rects.has(tex):
		_used_rects[tex] = Rect2(tex.get_image().get_used_rect())
	return _used_rects[tex]
