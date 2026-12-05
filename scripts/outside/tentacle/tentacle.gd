extends Node2D
## The player's shadow tentacle. Aim with the mouse, press the "tentacle" action to use.
##
## Instance scenes/tentacle/tentacle.tscn as a child of the player, placed where
## the tentacle should come out. Hovering a TentacleTarget within `reach`
## highlights it; clicking extends the tentacle, calls target.activate() when the
## tip arrives, then retracts. Clicking with nothing hovered whiffs toward the mouse.

## Emitted when the tip reaches a target (right after target.activate()).
signal used(target: TentacleTarget)
## Emitted when the tip reaches empty space.
signal missed

enum State { IDLE, EXTENDING, RETRACTING }

## Max distance (px) from this node to a target's position.
@export var reach := 160.0
## When false, nothing is highlighted and clicks are ignored.
@export var enabled := true
## Input action that fires the tentacle.
@export var action := &"tentacle"
@export var extend_time := 0.12
@export var retract_time := 0.18
## Draw the reach circle (debug / tutorial).
@export var show_reach := false

@export_group("Look")
@export var segments := 16
@export var wave_amplitude := 6.0
@export var wave_speed := 14.0

var _state := State.IDLE
var _hovered: TentacleTarget
var _goal_target: TentacleTarget
var _tip_goal := Vector2.ZERO # global position
var _progress := 0.0 # 0 = retracted, 1 = fully extended
var _time := 0.0

@onready var _line: Line2D = %Line


func _ready() -> void:
	if not InputMap.has_action(action):
		push_warning("Tentacle: input action '%s' is missing from the Input Map." % action)
	_line.visible = false


## True if the target is close enough to use. The darkness rule will go here too.
func can_reach(target: TentacleTarget) -> bool:
	return global_position.distance_to(target.global_position) <= reach


func is_busy() -> bool:
	return _state != State.IDLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(action):
		_fire()


func _process(delta: float) -> void:
	_time += delta
	_set_hovered(_find_hovered() if enabled and _state == State.IDLE else null)

	match _state:
		State.EXTENDING:
			if is_instance_valid(_goal_target):
				_tip_goal = _goal_target.global_position
			_progress = minf(_progress + delta / extend_time, 1.0)
			if _progress >= 1.0:
				_arrive()
		State.RETRACTING:
			_progress = maxf(_progress - delta / retract_time, 0.0)
			if _progress <= 0.0:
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
	_line.visible = true


func _arrive() -> void:
	_state = State.RETRACTING
	if is_instance_valid(_goal_target):
		_goal_target.activate()
		used.emit(_goal_target)
	else:
		missed.emit()
	_goal_target = null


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


## Wavy line from this node to the tip; the wave is strongest mid-length.
func _update_line() -> void:
	var tip := to_local(_tip_goal) * ease(_progress, 0.5)
	var normal := tip.orthogonal().normalized()
	var points := PackedVector2Array()
	for i in segments + 1:
		var t := float(i) / segments
		var wave := sin(t * PI) * sin(_time * wave_speed - t * 6.0) * wave_amplitude
		points.append(tip * t + normal * wave)
	_line.points = points
