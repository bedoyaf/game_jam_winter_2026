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

var _state := State.IDLE
var _hovered: TentacleTarget
var _goal_target: TentacleTarget
var _tip_goal := Vector2.ZERO # global position
var _phase := 0.0 # 0..1 through the current state
var _length := 0.0 # how much of the path is out: 0 = retracted, 1 = at the goal
var _retract_from := 1.0
var _time := 0.0
var _base_width := 1.0

@onready var _line: Line2D = %Line


func _ready() -> void:
	if not InputMap.has_action(action):
		push_warning("Tentacle: input action '%s' is missing from the Input Map." % action)
	_base_width = _line.width
	_line.visible = false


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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(action):
		_fire()


func _process(delta: float) -> void:
	_time += delta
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


## The visible part (0.._length) of an upward-bowing curve to the goal, with a travelling
## wave that is strongest mid-length (the tip stays on the curve so it lands precisely).
func _update_line() -> void:
	var goal := to_local(_tip_goal)
	var up := goal.orthogonal().normalized()
	if up.y > 0.0:
		up = -up
	var control := goal * 0.5 + up * goal.length() * arc
	# Searching wiggle while reaching, calmer once it holds on.
	var wiggle := 1.0
	match _state:
		State.EXTENDING:
			wiggle = lerpf(1.4, 0.6, _phase)
		State.GRABBING:
			wiggle = 0.4
		State.RETRACTING:
			wiggle = 0.8
	var points := PackedVector2Array()
	for i in segments + 1:
		var u := float(i) / segments
		var t := u * _length
		var p := (1.0 - t) * (1.0 - t) * Vector2.ZERO + 2.0 * (1.0 - t) * t * control + t * t * goal
		var wave := sin(u * PI) * sin(_time * wave_speed - u * 6.0) * wave_amplitude * wiggle
		points.append(p + up * wave)
	_line.points = points
	# Thin while it creeps out, a squeeze pulse while it grabs.
	var width := lerpf(0.55, 1.0, clampf(_length, 0.0, 1.0))
	if _state == State.GRABBING:
		width *= 1.0 + 0.25 * sin(PI * _phase)
	_line.width = _base_width * width
