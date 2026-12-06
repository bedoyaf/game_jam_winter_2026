@tool
extends "res://scripts/outside/tentacle/tentacle.gd"
## The tentacle as a cutscene prop: same look as the player's tentacle (use it as the script of a
## tentacle.tscn instance), but driven by keyframes instead of the mouse.
## Animate `length` (0 = in, 1 = at the goal), aim with `goal_node` or `goal`, and switch
## `carrying` on to drag `carry` (e.g. an actor) along with the tip.

## Aim at this node (e.g. a Marker2D on the sister). Empty = use `goal`.
@export var goal_node: Node2D
## Where the tip goes, relative to the tentacle's base (used when goal_node is empty).
@export var goal := Vector2(600.0, -400.0)
## How far out it is: 0 = hidden, 1 = touching the goal (a little over 1 overshoots).
@export_range(0.0, 1.2, 0.01) var length := 0.0
## Wiggle strength (1 = searching, 0.4 = holding still).
@export_range(0.0, 3.0, 0.05) var wiggle := 1.0
## Thickness multiplier (key it for a squeeze).
@export_range(0.0, 3.0, 0.05) var thickness := 1.0
## While on, `carry` is moved with the tip (it keeps the offset it had when carrying started).
@export var carrying := false:
	set(v):
		if v and not carrying and is_instance_valid(carry) and is_node_ready():
			_carry_offset = carry.global_position - tip_position()
		carrying = v
@export var carry: Node2D

var _carry_offset := Vector2.ZERO


func _unhandled_input(_event: InputEvent) -> void:
	pass  # keyframes only, never the mouse


func _process(delta: float) -> void:
	_time += delta
	if Engine.is_editor_hint() and not editor_preview:
		return
	var line := _line
	if Engine.is_editor_hint():
		if _preview == null:
			_update_preview()  # builds the preview line once
		line = _preview
		if line == null:
			return
	var tip_goal := goal_node.global_position if is_instance_valid(goal_node) else to_global(goal)
	line.visible = length > 0.001
	_shape(line, _tip, to_local(tip_goal), length, wiggle, _base_width_now() * thickness * lerpf(0.55, 1.0, clampf(length, 0.0, 1.0)))
	if carrying and is_instance_valid(carry) and not Engine.is_editor_hint():
		carry.global_position = tip_position() + _carry_offset


func tip_position() -> Vector2:
	if _line == null or _line.get_point_count() == 0:
		return global_position
	return _line.to_global(_line.get_point_position(_line.get_point_count() - 1))


func _base_width_now() -> float:
	return _base_width if not Engine.is_editor_hint() else _line.width
