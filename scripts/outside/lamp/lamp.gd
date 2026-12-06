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

@export_group("Art")
## Drawing of the lamp (e.g. lamp_inside.png), shown while off (and on, if art_on is empty).
## Empty = the placeholder shapes.
@export var art: Texture2D:
	set(v): art = v; queue_redraw_art()
## Drawing shown while the lamp is on (e.g. hanging_lamp_on.png); same canvas as `art`. Empty = `art`.
@export var art_on: Texture2D:
	set(v): art_on = v; queue_redraw_art()
## Where the bulb is on the drawing (canvas px). The light comes from there, the lamp's origin.
@export var art_bulb := Vector2(645.0, 515.0):
	set(v): art_bulb = v; queue_redraw_art()
## Size of the bulb glow drawn at full brightness while the lamp is on (canvas px, square).
@export var art_bulb_size := 190.0
## Height of the drawn part of the art in world units (without the stand).
@export var art_height := 560.0:
	set(v): art_height = v; queue_redraw_art()
## Mirror the drawing (shade on the other side).
@export var art_flip := false:
	set(v): art_flip = v; queue_redraw_art()
## Floor lamp: the stem stretches down so the base stands on the floor (world y = 0).
@export var to_floor := false:
	set(v): to_floor = v; queue_redraw_art()
## Hanging lamp: the cord (the row `art_stem_y`) stretches up to the ceiling at world y `ceiling_y`.
@export var to_ceiling := false:
	set(v): to_ceiling = v; queue_redraw_art()
@export var ceiling_y := -4066.0:
	set(v): ceiling_y = v; queue_redraw_art()
## A row of the drawing that crosses only the stem (canvas px): it is stretched to make the stand.
@export var art_stem_y := 800.0

static var _used_cache := {}  # image path -> its opaque rect

@onready var _bulb: CanvasItem = %Bulb
@onready var _target: TentacleTarget = %TentacleTarget
var _dust: CPUParticles2D
var _art_node: Node2D  # draws `art` above the placeholder body (lit)
var _drawn_on := false  # which drawing (on/off) was drawn last


func _ready() -> void:
	if art:
		_build_art()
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
	if _art_node and art_on and enabled != _drawn_on:
		_art_node.queue_redraw()  # swap to the on / off drawing


# ---- art (instead of the placeholder shapes)

func _build_art() -> void:
	for child in get_children():  # the placeholder shapes (Body, Pole, Arm, Shade...)
		if child is ColorRect or child is Polygon2D:
			child.visible = false
	_art_node = Node2D.new()
	_art_node.draw.connect(_draw_art)
	add_child(_art_node)  # not owned, so never saved into the scene
	if Engine.is_editor_hint():
		return
	# The bulb at full brightness while on, instead of the placeholder bulb.
	var glow := Node2D.new()
	glow.draw.connect(_draw_art_bulb.bind(glow))
	_bulb.visible = false
	_bulb.get_parent().add_child(glow)
	_bulb = glow


func queue_redraw_art() -> void:
	if art and not _art_node and is_node_ready():
		_build_art()  # art set later in the Inspector
	if _art_node:
		_art_node.queue_redraw()


func _art_scale() -> float:
	return art_height / maxf(_used(art).size.y, 1.0)


## A rect of the drawing (canvas px) -> lamp space, the bulb at the origin.
func _art_rect(src: Rect2, s: float) -> Rect2:
	var r := Rect2((src.position - art_bulb) * s, src.size * s)
	if art_flip:
		r.position.x = -r.end.x
	return r


func _draw_art() -> void:
	_drawn_on = enabled
	var tex := art_on if art_on and enabled else art
	var used := _used(art)
	var s := _art_scale()
	var head := Rect2(used.position, Vector2(used.size.x, art_stem_y - used.position.y))
	var base := Rect2(used.position.x, art_stem_y, used.size.x, used.end.y - art_stem_y)
	var row := Rect2(used.position.x, art_stem_y, used.size.x, 1.0)
	var h := _art_rect(head, s)
	var b := _art_rect(base, s)
	if to_floor:  # the stem grows down: the base moves down to the floor
		var stand := maxf(0.0, -global_position.y - b.end.y)
		b.position.y += stand
		var r := _art_rect(row, s)
		r.size.y = stand
		_art_node.draw_texture_rect_region(tex, r, row)
	elif to_ceiling:  # the cord grows up: the top part moves up to the ceiling
		var stand := maxf(0.0, (global_position.y + h.position.y) - ceiling_y)
		h.position.y -= stand
		var r := _art_rect(row, s)
		r.position.y = h.end.y
		r.size.y = stand
		_art_node.draw_texture_rect_region(tex, r, row)
	_art_node.draw_texture_rect_region(tex, h, head)
	_art_node.draw_texture_rect_region(tex, b, base)


func _draw_art_bulb(on: Node2D) -> void:
	var src := Rect2(art_bulb - Vector2.ONE * art_bulb_size * 0.5, Vector2.ONE * art_bulb_size)
	on.draw_texture_rect_region(art_on if art_on else art, _art_rect(src, _art_scale()), src)


## The opaque part of an image, measured once per image for the whole game.
static func _used(tex: Texture2D) -> Rect2:
	var key := tex.resource_path
	if not _used_cache.has(key):
		var img := tex.get_image()
		if img and img.is_compressed():
			img.decompress()
		_used_cache[key] = Rect2(img.get_used_rect()) if img else Rect2(Vector2.ZERO, tex.get_size())
	return _used_cache[key]
