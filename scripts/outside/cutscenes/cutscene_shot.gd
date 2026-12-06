@tool
class_name CutsceneShot
extends Node2D
## A virtual camera for cutscenes (like a Cinemachine virtual camera). Place it where the camera
## should look; the editor draws the frame it shows. The CutsceneCamera films the shot with the
## highest `priority` and blends to a new one over that shot's `blend_time`.
## Animate it in the AnimationPlayer: position (pan), zoom (zoom in/out), priority (cuts),
## follow / follow_offset (track an actor).

## Highest priority among the scene's shots is live. Key it in the AnimationPlayer to cut.
@export var priority := 0
## Camera zoom while this shot is live (0.2 = the gameplay camera; bigger = closer).
@export_range(0.02, 2.0, 0.005) var zoom := 0.2:
	set(v): zoom = v; queue_redraw()
## Seconds to blend from the previous shot to this one. 0 = hard cut.
@export_range(0.0, 10.0, 0.05) var blend_time := 1.0
@export var blend_trans := Tween.TRANS_SINE
@export var blend_ease := Tween.EASE_IN_OUT
## Follow this node (e.g. an actor) instead of standing still; the shot's own position is ignored.
@export var follow: Node2D
## Offset from the followed node (world units). -1620 up = framed like the gameplay camera.
@export var follow_offset := Vector2(0.0, -1620.0)
## 0 = snap to the followed node, higher = the camera lags behind it more softly.
@export_range(0.0, 20.0, 0.1) var follow_damping := 0.0
## Frame colour in the editor.
@export var frame_color := Color(0.3, 0.8, 1.0, 0.8):
	set(v): frame_color = v; queue_redraw()

var _smoothed := Vector2.INF


func _enter_tree() -> void:
	add_to_group("cutscene_shot")


## Where the camera looks while this shot is live (global).
func target_position(delta: float) -> Vector2:
	if not is_instance_valid(follow):
		_smoothed = Vector2.INF
		return global_position
	var goal := follow.global_position + follow_offset
	if follow_damping <= 0.0 or _smoothed == Vector2.INF:
		_smoothed = goal
	else:
		_smoothed = _smoothed.lerp(goal, 1.0 - exp(-delta * 20.0 / follow_damping))
	return _smoothed


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()  # follows the followed node's preview position


# Editor only: the frame this shot films.
func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var view := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width", 1920),
			ProjectSettings.get_setting("display/window/size/viewport_height", 1080)) / zoom
	var center := Vector2.ZERO
	if is_instance_valid(follow):
		center = to_local(follow.global_position + follow_offset)
	var w := 6.0 / zoom * 0.2
	draw_rect(Rect2(center - view * 0.5, view), frame_color, false, w)
	draw_line(center + Vector2(-view.x * 0.03, 0.0), center + Vector2(view.x * 0.03, 0.0), frame_color, w)
	draw_line(center + Vector2(0.0, -view.x * 0.03), center + Vector2(0.0, view.x * 0.03), frame_color, w)
	var font := ThemeDB.fallback_font
	var size := int(view.y * 0.035)
	draw_string(font, center - view * 0.5 + Vector2(w * 3.0, size * 1.2), "%s  (priority %d)" % [name, priority],
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, frame_color)
