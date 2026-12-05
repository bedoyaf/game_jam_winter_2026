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
## Frames drawn on the same canvas size share one figure rect (their union), so they line up the way
## the artist drew them; a frame on another canvas (e.g. a front-facing still) gets its own.

@export_group("Animation")
@export var idle_frames: Array[Texture2D] = []
@export var idle_fps := 10.0
@export var move_frames: Array[Texture2D] = []
@export var move_fps := 12.0
@export var gait_frames: Array[Texture2D] = []
@export var tremble_fps := 14.0
@export var tremble_time := 0.45  ## seconds trembling in place between steps
@export var step_time := 0.22  ## seconds of one step forward

var _rects := {}  # canvas size -> union of the frames' opaque rects
var _avg_speed := 0.0
var _anim_time := 0.0
var _last_x := 0.0
var _moving_for := 0.0  # > 0 while recently moved by a script
var _gait_stepping := false
var _gait_time := 0.0
var _gait_pair := 0


func _ready() -> void:
	super()
	_avg_speed = speed
	_last_x = global_position.x
	_build_rects()
	var first: Array[Texture2D] = idle_frames if not idle_frames.is_empty() else gait_frames
	if not first.is_empty():
		_show(first[0])


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var walking := active and _wait <= 0.0 and not _queue.is_empty() and (_queue[0] as Dictionary).has("walk")
	if walking and gait_frames.size() >= 4:
		_gait(delta)
	else:
		speed = _avg_speed
		_gait_stepping = false
		_gait_time = 0.0
	super(delta)
	_anim_time += delta
	if absf(global_position.x - _last_x) > 0.5:
		_moving_for = 0.15
	else:
		_moving_for -= delta
	_last_x = global_position.x
	if walking and gait_frames.size() >= 4:
		return  # _gait picked the frame
	if (walking or _moving_for > 0.0) and not move_frames.is_empty():
		_show(move_frames[int(_anim_time * move_fps) % move_frames.size()])
	elif not idle_frames.is_empty():
		_show(idle_frames[int(_anim_time * idle_fps) % idle_frames.size()])


## Tremble in place on one frame pair, step forward, tremble on the other pair, step...
func _gait(delta: float) -> void:
	_gait_time += delta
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


func _build_rects() -> void:
	var all: Array[Texture2D] = []
	all.append_array(idle_frames)
	all.append_array(move_frames)
	all.append_array(gait_frames)
	for tex in all:
		if tex == null:
			continue
		var img := tex.get_image()
		if img == null:
			continue
		if img.is_compressed():
			img.decompress()
		var used := img.get_used_rect()
		var key := tex.get_size()
		_rects[key] = (_rects[key] as Rect2).merge(Rect2(used)) if _rects.has(key) else Rect2(used)
