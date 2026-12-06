@tool
extends "res://scripts/outside/level_book/npc.gd"
## An NPC (npc.gd: steps, sight, candle) with sprite animation. Use it instead of npc.gd on a node
## and fill the frames under "Animation". Frames are right-facing; they're mirrored for facing left.
##
## - Standing: loops `idle_frames` at `idle_fps`.
## - Moving (walk steps, or a script moving the node): loops `move_frames` at `move_fps`.
## - Shaky gait (the old man): with 4 `gait_frames` [a1, a2, b1, b2], a walk step becomes
##   tremble in place on a1/a2, one step forward, tremble on b1/b2, step, ... `speed` stays the
##   average speed, so routes take as long as before.
## - Hurry: while `hurry` is on, walk steps go at `hurry_speed`; the shaky gait then steps
##   a1, b1, a1... without trembling (e.g. the old man rushing to his study).
## Frames drawn on the same canvas size share one figure rect (their union), so they line up the way
## the artist drew them; a frame on another canvas (e.g. a front-facing still) gets its own.
## - Sitting: with `sit_frames`, standing still on his seat (where the node starts) loops them
##   (`sleep_frames` while `sleeping`). They're drawn whole, as drawn (a front view with the chair
##   in the drawing; `sit_mirror` flips them and the seat), on the same canvas as the standing
##   frames. `seat_texture` is the empty chair, drawn on the seat while he's up.
## - Snow puffs: with `snow_puffs` on, every `step_length` walked kicks a puff of snow from the
##   feet, like the player's (cutscene actors walking in the snow).

@export_group("Animation")
@export var idle_frames: Array[Texture2D] = []
@export var idle_fps := 10.0
@export var move_frames: Array[Texture2D] = []
@export var move_fps := 12.0
@export var gait_frames: Array[Texture2D] = []
@export var tremble_fps := 8.0
@export var tremble_time := 0.45  ## seconds trembling in place between steps
@export var step_time := 0.22  ## seconds of one step forward
@export var hurry_speed := 2400.0  ## world units / s of walk steps while `hurry` is on

## Walk steps go at `hurry_speed` (and the gait doesn't tremble) while this is on.
var hurry := false

@export_group("Sitting")
## Frames while he sits on his seat (the node's start x). Empty = he never sits.
@export var sit_frames: Array[Texture2D] = []
@export var sit_fps := 1.5
## Frames while `sleeping` is on and he's on his seat. Empty = the sit frames.
@export var sleep_frames: Array[Texture2D] = []
@export var sleep_fps := 1.0
## The empty seat, drawn on the seat while he's up (same canvas as the sit frames).
@export var seat_texture: Texture2D
## Part of the sit/seat images to draw (canvas px), to leave out stray specks. Empty = all of it.
@export var sit_region := Rect2()
## Mirror the sit/sleep frames and the empty seat (e.g. the drawing looks right, he should look left).
@export var sit_mirror := false:
	set(v): sit_mirror = v; queue_redraw()

@export_group("Snow puffs")
## Kick a puff of snow at every footstep while moving (scaled to `body_height`).
@export var snow_puffs := false
## World units walked per footstep.
@export var step_length := 420.0

## Set by the level: the sleep frames instead of the sit frames while on the seat.
var sleeping := false

const SEAT_TOLERANCE := 30.0  # world units from the seat that still count as on it
var _seat_x := 0.0
var _seat: Node2D  # draws the empty seat; a sibling, so it stays when he walks or hides
var _on_seat := false

var _rects := {}  # canvas size -> union of the frames' opaque rects
static var _used_cache := {}  # image path -> its opaque rect
var _avg_speed := 0.0
var _anim_time := 0.0
var _last_x := 0.0
var _moving_for := 0.0  # > 0 while recently moved by a script
var _gait_stepping := false
var _gait_time := 0.0
var _gait_pair := 0
var _walked := 0.0  # since the last footstep (snow puffs)
var _puffs: Array[CPUParticles2D] = []
var _next_puff := 0


func _ready() -> void:
	super()
	_avg_speed = speed
	_last_x = global_position.x
	_build_rects()
	var first: Array[Texture2D] = idle_frames if not idle_frames.is_empty() else gait_frames
	if not first.is_empty():
		_show(first[0])
	if not Engine.is_editor_hint() and snow_puffs:
		for i in 4:  # a small pool, so puffs can overlap
			_puffs.append(_make_puff())
	if Engine.is_editor_hint() or sit_frames.is_empty():
		return
	_seat_x = global_position.x
	if seat_texture:
		_seat = Node2D.new()
		_seat.texture_filter = texture_filter
		_seat.draw.connect(_draw_seat)
		add_sibling.call_deferred(_seat)  # not owned, so never saved
		_place_seat.call_deferred()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var walking := active and _wait <= 0.0 and not _queue.is_empty() and (_queue[0] as Dictionary).has("walk")
	if walking and gait_frames.size() >= 4:
		_gait(delta)
	else:
		speed = hurry_speed if hurry and walking else _avg_speed
		_gait_stepping = false
		_gait_time = 0.0
	super(delta)
	_anim_time += delta
	var dx := global_position.x - _last_x
	if not _puffs.is_empty():
		_walked += absf(dx)
		if _walked >= step_length:
			_walked = fmod(_walked, step_length)
			_puff(signf(dx))
	if absf(dx) > 0.5:
		_moving_for = 0.15
	else:
		_moving_for -= delta
	_last_x = global_position.x
	if walking and gait_frames.size() >= 4:
		return  # _gait picked the frame
	var moving := walking or _moving_for > 0.0
	var seated := not sit_frames.is_empty() and not moving and absf(global_position.x - _seat_x) < SEAT_TOLERANCE
	if seated != _on_seat:
		_on_seat = seated
		if _seat:
			_seat.visible = not seated  # the sit frames have the chair in them
		queue_redraw()
	if seated:
		var frames := sleep_frames if sleeping and not sleep_frames.is_empty() else sit_frames
		var fps := sleep_fps if sleeping and not sleep_frames.is_empty() else sit_fps
		_show(frames[int(_anim_time * fps) % frames.size()])
	elif moving and not move_frames.is_empty():
		_show(move_frames[int(_anim_time * move_fps) % move_frames.size()])
	elif not idle_frames.is_empty():
		_show(idle_frames[int(_anim_time * idle_fps) % idle_frames.size()])


## Tremble in place on one frame pair, step forward, tremble on the other pair, step...
func _gait(delta: float) -> void:
	_gait_time += delta
	if hurry:  # quick steps, no trembling
		speed = hurry_speed
		if _gait_time >= step_time:
			_gait_time = 0.0
			_gait_pair = 1 - _gait_pair
		_show(gait_frames[_gait_pair * 2])
		return
	if not _gait_stepping:
		speed = 0.0
		_show(gait_frames[_gait_pair * 2 + int(_gait_time * tremble_fps) % 2])
		if _gait_time >= tremble_time:
			_gait_stepping = true
			_gait_time = 0.0
			_gait_pair = 1 - _gait_pair
	else:
		speed = _avg_speed * (tremble_time + step_time) / step_time
		_show(gait_frames[_gait_pair * 2])
		if _gait_time >= step_time:
			_gait_stepping = false
			_gait_time = 0.0


func _show(tex: Texture2D) -> void:
	if tex == null or tex == texture:
		return
	texture = tex
	var key := tex.get_size()
	if _rects.has(key):
		figure_rect = _rects[key]


## A frame's opaque rect, measured once per image for the whole game (reading big images is slow,
## and levels reload every time you're caught).
static func _used_rect(tex: Texture2D) -> Rect2:
	var key := tex.resource_path
	if not _used_cache.has(key):
		var img := tex.get_image()
		if img and img.is_compressed():
			img.decompress()
		_used_cache[key] = Rect2(img.get_used_rect()) if img else Rect2()
	return _used_cache[key]


func _draw() -> void:
	if not _on_seat or texture == null:
		super()
		return
	var src := _sit_src(texture)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if sit_mirror else 1.0, 1.0))
	draw_texture_rect_region(texture, _canvas_to_local(src), src)
	draw_set_transform(Vector2.ZERO)


## The empty seat, in the seat node's own space (it stands where he sits).
func _draw_seat() -> void:
	var src := _sit_src(seat_texture)
	_seat.draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if sit_mirror else 1.0, 1.0))
	_seat.draw_texture_rect_region(seat_texture, _canvas_to_local(src), src)
	_seat.draw_set_transform(Vector2.ZERO)


func _place_seat() -> void:
	get_parent().move_child(_seat, get_index())  # just behind him
	_seat.global_position = Vector2(_seat_x, global_position.y)
	_seat.z_index = z_index
	_seat.z_as_relative = z_as_relative


## A puff of snow from the landing foot, thrown back against the walking direction (player.gd's look).
func _puff(dir: float) -> void:
	var k := body_height / 990.0
	var p := _puffs[_next_puff]
	_next_puff = (_next_puff + 1) % _puffs.size()
	p.position = Vector2(dir * 250.0 * k, -20.0 * k)
	p.direction = Vector2(-dir, -1.4)
	p.restart()


func _make_puff() -> CPUParticles2D:
	var k := body_height / 990.0
	var p := CPUParticles2D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = 7
	p.lifetime = 0.55
	p.explosiveness = 0.85
	var dot := Gradient.new()
	dot.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	dot.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = dot
	tex.width = 32
	tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	p.texture = tex
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(70.0, 8.0) * k
	p.spread = 35.0
	p.gravity = Vector2(0.0, 3000.0 * k)
	p.initial_velocity_min = 350.0 * k
	p.initial_velocity_max = 800.0 * k
	p.scale_amount_min = 0.6 * k
	p.scale_amount_max = 1.4 * k
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.92, 0.94, 1, 0.9), Color(0.92, 0.94, 1, 0)])
	p.color_ramp = ramp
	add_child(p)  # not owned, so never saved
	return p


func _sit_src(tex: Texture2D) -> Rect2:
	return sit_region if sit_region.has_area() else Rect2(Vector2.ZERO, tex.get_size())


## A rect on the frames' canvas -> local space, placed the way the standing frames are (unmirrored).
func _canvas_to_local(r: Rect2) -> Rect2:
	var s := body_height / figure_rect.size.y
	var anchor := Vector2(figure_rect.position.x + figure_rect.size.x * 0.5, figure_rect.end.y)
	return Rect2((r.position - anchor) * s, r.size * s)


func _build_rects() -> void:
	var all: Array[Texture2D] = []
	all.append_array(idle_frames)
	all.append_array(move_frames)
	all.append_array(gait_frames)
	for tex in all:
		if tex == null:
			continue
		var used := _used_rect(tex)
		if not used.has_area():
			continue
		var key := tex.get_size()
		_rects[key] = (_rects[key] as Rect2).merge(Rect2(used)) if _rects.has(key) else Rect2(used)
