@tool
extends Node2D
## The player's shadow tentacle. Aim with the mouse, press the "tentacle" action to use.
##
## Instance scenes/tentacle/tentacle.tscn as a child of the player, placed where
## the tentacle should come out. Hovering a TentacleTarget within `reach`
## highlights it. Clicking makes the tentacle creep out along an arc, grab and tug
## the target (target.activate() fires on the tug), then whip back. Clicking with
## nothing hovered whiffs toward the mouse.
## Setting `enabled` to false (e.g. while the player walks) pulls a reaching
## tentacle back without using the target.
##
## Art: the body is the `Line` node's texture (one horizontal strip, base left, tip end right,
## Texture Mode = Stretch, Default Color white); the end is `tip_texture` (pointing right), placed
## and turned on the end of the line. Open tentacle.tscn to see a live preview in the editor.

## Emitted when the tentacle tugs a target (right after target.activate()).
signal used(target: TentacleTarget)
## Emitted when the tip reaches empty space.
signal missed

enum State { IDLE, EXTENDING, GRABBING, RETRACTING }

## Max distance (px) from this node to a target's position.
@export var reach := 160.0
## When false, nothing is highlighted, clicks are ignored and a reach in progress pulls back.
@export var enabled := true
## Input action that fires the tentacle.
@export var action := &"tentacle"
## Seconds to creep out to the target.
@export var extend_time := 0.8
## Seconds the tip holds and tugs the target before it activates.
@export var grab_time := 0.3
## Seconds to whip back.
@export var retract_time := 0.45
## Draw the reach circle (debug / tutorial).
@export var show_reach := false

@export_group("Look")
@export var segments := 24
@export var wave_amplitude := 6.0
@export var wave_speed := 14.0
## How far the path bows upward, as a fraction of the distance to the tip.
@export var arc := 0.25
## How far past the target the tip pokes before settling (fraction of the distance).
@export var overshoot := 0.06

@export_group("Art")
## The tentacle body: one horizontal strip, base on the left, end on the right. Stretched along
## the whole tentacle at any length, shown in its own colours. Empty = the plain black line.
@export var body_texture: Texture2D
## The tentacle's end (claw, hand...), drawn pointing right; its left-middle sits on the end of the
## line and it turns with it. Empty = no tip.
@export var tip_texture: Texture2D
## Tip height as a multiple of the line's Width (so it scales with the tentacle in every level).
@export var tip_size := 1.0
## How many of the tip image's pixels slide back over the body, to hide the seam.
@export var tip_overlap := 0.0

## The player's body sprite: the tentacle is hidden where it overlaps it, so it comes out from behind
## the body (the tentacle is drawn above the lighting, the player under it). Empty = always on top.
@export var body: Sprite2D

@export_group("Sound")
## Played (through AudioManager) when the tentacle shoots out; faded out once it's back in.
## A name under content/sfx/, empty = silent.
@export var sound := "shoggoth/tentacle_squatch"
@export var sound_db := -4.0

@export_group("Editor preview")
## Show a sample tentacle in the editor. Always on while tentacle.tscn itself is open.
@export var editor_preview := false
## Where the preview reaches to, as a fraction of `reach` (x right, y down).
@export var preview_goal := Vector2(0.75, -0.3)

var _state := State.IDLE
var _hovered: TentacleTarget
var _goal_target: TentacleTarget
var _tip_goal := Vector2.ZERO # global position
var _phase := 0.0 # 0..1 through the current state
var _length := 0.0 # how much of the path is out: 0 = retracted, 1 = at the goal
var _retract_from := 1.0
var _time := 0.0
var _base_width := 1.0
var _tip: Sprite2D  # generated, never saved: on the Line in game, on the preview line in the editor
var _preview: Line2D  # editor only: a copy of Line's look, so the real Line is never modified
var _sound_player: AudioStreamPlayer  # the AudioManager player of the current reach's sound
var _mask: ShaderMaterial  # hides the tentacle behind `body` (content/shaders/tentacle_behind_body.gdshader)

@onready var _line: Line2D = %Line


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if not InputMap.has_action(action):
		push_warning("Tentacle: input action '%s' is missing from the Input Map." % action)
	_base_width = _line.width
	_line.visible = false
	_apply_body(_line)
	_tip = _make_tip(_line)
	if body:
		_mask = ShaderMaterial.new()
		_mask.shader = preload("res://content/shaders/tentacle_behind_body.gdshader")
		_line.material = _mask
		_tip.material = _mask


## True if the target is close enough to use. The darkness rule will go here too.
func can_reach(target: TentacleTarget) -> bool:
	return global_position.distance_to(target.global_position) <= reach


## Global position of the tip while the tentacle is out; its base (this node) when it's in.
func tip_position() -> Vector2:
	if _state == State.IDLE or _line.get_point_count() == 0:
		return global_position
	return _line.to_global(_line.get_point_position(_line.get_point_count() - 1))


func is_busy() -> bool:
	return _state != State.IDLE


## Scripted use (e.g. the main menu): creeps out to `target` and tugs it, the same as a click on
## it, but ignores the mouse and `reach`. Returns false (and does nothing) while busy or disabled.
func reach_to(target: TentacleTarget) -> bool:
	if not enabled or _state != State.IDLE or target == null:
		return false
	_set_hovered(null)
	_goal_target = target
	_tip_goal = target.global_position
	_state = State.EXTENDING
	_phase = 0.0
	_length = 0.0
	_line.visible = true
	_start_sound()
	return true


func _exit_tree() -> void:
	_stop_sound()  # e.g. the scene changes mid-reach


func _unhandled_input(event: InputEvent) -> void:
	if not Engine.is_editor_hint() and event.is_action_pressed(action):
		_fire()


func _process(delta: float) -> void:
	_time += delta
	if Engine.is_editor_hint():
		_update_preview()
		return
	_update_mask()
	_set_hovered(_find_hovered() if enabled and _state == State.IDLE else null)
	if not enabled and (_state == State.EXTENDING or _state == State.GRABBING):
		_goal_target = null
		_start_retract()

	match _state:
		State.EXTENDING:
			if is_instance_valid(_goal_target):
				_tip_goal = _goal_target.global_position
			_phase = minf(_phase + delta / extend_time, 1.0)
			# Slow creep that speeds up, pokes a little past the goal, then settles on it.
			_length = smoothstep(0.0, 1.0, _phase) \
					+ overshoot * sin(PI * clampf((_phase - 0.7) / 0.3, 0.0, 1.0))
			if _phase >= 1.0:
				_arrive()
		State.GRABBING:
			if is_instance_valid(_goal_target):
				_tip_goal = _goal_target.global_position
			_phase = minf(_phase + delta / grab_time, 1.0)
			_length = 1.0 - 0.05 * sin(PI * _phase) # the tug
			if _phase >= 1.0:
				_tug()
		State.RETRACTING:
			_phase = minf(_phase + delta / retract_time, 1.0)
			_length = _retract_from * (1.0 - _phase * _phase) # starts slow, whips back
			if _phase >= 1.0:
				_state = State.IDLE
				_line.visible = false
				_stop_sound()

	if _state != State.IDLE:
		_update_line()
	if show_reach:
		queue_redraw()


func _draw() -> void:
	if show_reach:
		draw_arc(Vector2.ZERO, reach, 0.0, TAU, 64, Color(1, 1, 1, 0.25), 1.0)


func _fire() -> void:
	if not enabled or _state != State.IDLE:
		return
	_goal_target = _hovered
	if _goal_target:
		_tip_goal = _goal_target.global_position
	else:
		var aim := get_global_mouse_position() - global_position
		_tip_goal = global_position + aim.limit_length(reach)
	_set_hovered(null)
	_state = State.EXTENDING
	_phase = 0.0
	_length = 0.0
	_line.visible = true
	_start_sound()


func _start_sound() -> void:
	if sound.is_empty():
		return
	_stop_sound()
	_sound_player = AudioManager.play_sfx(sound, sound_db)


## The sound file is longer than one reach: fade it out quickly once the tentacle is back.
func _stop_sound() -> void:
	var p := _sound_player
	_sound_player = null
	if p == null or not is_instance_valid(p) or not p.playing:
		return
	var stream := p.stream
	var tw := p.create_tween()  # the player belongs to AudioManager
	tw.tween_property(p, "volume_db", -60.0, 0.15)
	tw.tween_callback(func() -> void:
		if p.stream == stream:  # not reused by another sound meanwhile
			p.stop())


func _arrive() -> void:
	if is_instance_valid(_goal_target):
		_state = State.GRABBING
		_phase = 0.0
	else:
		_goal_target = null
		missed.emit()
		_start_retract()


func _tug() -> void:
	if is_instance_valid(_goal_target):
		_goal_target.activate()
		used.emit(_goal_target)
	_goal_target = null
	_start_retract()


func _start_retract() -> void:
	_state = State.RETRACTING
	_phase = 0.0
	_retract_from = _length


func _find_hovered() -> TentacleTarget:
	var mouse := get_global_mouse_position()
	var best: TentacleTarget = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group(TentacleTarget.GROUP):
		var target := node as TentacleTarget
		if target == null or not target.enabled or not can_reach(target):
			continue
		var dist := target.global_position.distance_to(mouse)
		if dist <= target.hover_radius and dist < best_dist:
			best = target
			best_dist = dist
	return best


func _set_hovered(target: TentacleTarget) -> void:
	if target == _hovered:
		return
	if is_instance_valid(_hovered):
		_hovered.highlighted = false
	_hovered = target
	if _hovered:
		_hovered.highlighted = true


func _update_line() -> void:
	# Searching wiggle while reaching, calmer once it holds on.
	var wiggle := 1.0
	match _state:
		State.EXTENDING:
			wiggle = lerpf(1.4, 0.6, _phase)
		State.GRABBING:
			wiggle = 0.4
		State.RETRACTING:
			wiggle = 0.8
	# Thin while it creeps out, a squeeze pulse while it grabs.
	var width := lerpf(0.55, 1.0, clampf(_length, 0.0, 1.0))
	if _state == State.GRABBING:
		width *= 1.0 + 0.25 * sin(PI * _phase)
	_shape(_line, _tip, to_local(_tip_goal), _length, wiggle, _base_width * width)


## Sets `line` to the visible part (0..length) of an upward-bowing curve to `goal` (local), with a
## travelling wave that is strongest mid-length (the tip stays on the curve so it lands precisely),
## and puts `tip` on its end.
func _shape(line: Line2D, tip: Sprite2D, goal: Vector2, length: float, wiggle: float, width: float) -> void:
	var up := goal.orthogonal().normalized()
	if up.y > 0.0:
		up = -up
	var control := goal * 0.5 + up * goal.length() * arc
	var points := PackedVector2Array()
	for i in segments + 1:
		var u := float(i) / segments
		var t := u * length
		var p := (1.0 - t) * (1.0 - t) * Vector2.ZERO + 2.0 * (1.0 - t) * t * control + t * t * goal
		var wave := sin(u * PI) * sin(_time * wave_speed - u * 6.0) * wave_amplitude * wiggle
		points.append(p + up * wave)
	line.points = points
	line.width = width
	_place_tip(tip, points, width)


## Feeds the mask the body's current frame and where it is on the canvas.
func _update_mask() -> void:
	if _mask == null or not _line.visible:
		return
	var inv := body.global_transform.affine_inverse()
	var r := body.get_rect()
	_mask.set_shader_parameter("enabled", body.texture != null and body.is_visible_in_tree())
	_mask.set_shader_parameter("body_tex", body.texture)
	_mask.set_shader_parameter("inv_x", inv.x)
	_mask.set_shader_parameter("inv_y", inv.y)
	_mask.set_shader_parameter("inv_o", inv.origin)
	_mask.set_shader_parameter("rect_pos", r.position)
	_mask.set_shader_parameter("rect_size", r.size)
	_mask.set_shader_parameter("flip_h", body.flip_h)


func _make_tip(parent: Node) -> Sprite2D:
	var tip := Sprite2D.new()
	tip.centered = false
	parent.add_child(tip)  # not owned, so never saved into the scene
	return tip


func _place_tip(tip: Sprite2D, points: PackedVector2Array, width: float) -> void:
	tip.texture = tip_texture
	tip.visible = tip_texture != null and points.size() >= 2
	if not tip.visible:
		return
	var h := float(tip_texture.get_height())
	var end := points[points.size() - 1]
	tip.position = end
	tip.rotation = (end - points[points.size() - 2]).angle()
	tip.offset = Vector2(-tip_overlap, -h * 0.5)
	tip.scale = Vector2.ONE * (width * tip_size / maxf(h, 1.0))


# ---------------------------------------------------------------- editor preview

func _update_preview() -> void:
	var wanted := editor_preview or (is_inside_tree() and get_tree().edited_scene_root == self)
	if not wanted or _line == null:
		if _preview:
			_preview.queue_free()
			_preview = null
		return
	if _preview == null:
		_preview = Line2D.new()
		add_child(_preview)  # not owned, so never saved into the scene
		_tip = _make_tip(_preview)
	for prop in ["texture", "texture_mode", "texture_filter", "texture_repeat", "width_curve",
			"default_color", "gradient", "joint_mode", "begin_cap_mode", "end_cap_mode",
			"antialiased", "material", "modulate", "self_modulate"]:
		_preview.set(prop, _line.get(prop))
	_apply_body(_preview)
	_shape(_preview, _tip, preview_goal * reach, 1.0, 1.0, _line.width)
	queue_redraw()


func _apply_body(line: Line2D) -> void:
	if body_texture:
		line.texture = body_texture
		line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		line.default_color = Color.WHITE
