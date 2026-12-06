class_name CutsceneCamera
extends Camera2D
## The real camera of a cutscene (like Cinemachine's brain). Films the CutsceneShot with the
## highest priority in the scene, blends when a different shot takes over, and can shake.
## Put one in the cutscene scene; it makes itself the current camera.

## Extra shake on top of the shot, in world units (decays by itself; see shake()).
@export var shake_strength := 0.0
## How fast the shake dies out (per second).
@export var shake_decay := 1.5

var _shot: CutsceneShot
var _from_pos := Vector2.ZERO
var _from_zoom := 0.2
var _blend := 1.0  # 0..1 through the current blend
var _time := 0.0


func _ready() -> void:
	position_smoothing_enabled = false
	make_current()


## Shake the camera: strength in world units, faded out over about `time` seconds.
func shake(strength: float, time := 0.6) -> void:
	shake_strength = maxf(shake_strength, strength)
	shake_decay = 1.0 / maxf(time, 0.05)


## The shot being filmed right now (null if the scene has none).
func current_shot() -> CutsceneShot:
	return _shot


func _process(delta: float) -> void:
	_time += delta
	var best := _best_shot()
	if best == null:
		return
	if best != _shot:
		var first := _shot == null
		_shot = best
		_from_pos = global_position
		_from_zoom = zoom.x
		_blend = 1.0 if first or best.blend_time <= 0.0 else 0.0
	if _blend < 1.0:
		_blend = minf(_blend + delta / _shot.blend_time, 1.0)
	var t := Tween.interpolate_value(0.0, 1.0, _blend, 1.0, _shot.blend_trans, _shot.blend_ease) as float
	var goal := _shot.target_position(delta)
	global_position = _from_pos.lerp(goal, t)
	var z := lerpf(_from_zoom, _shot.zoom, t)
	zoom = Vector2(z, z)
	offset = Vector2.ZERO
	if shake_strength > 0.0:
		offset = Vector2(sin(_time * 47.0) + sin(_time * 23.0), cos(_time * 41.0) + sin(_time * 19.0)) * 0.5 * shake_strength
		shake_strength = maxf(0.0, shake_strength - shake_strength * shake_decay * delta - delta)


func _best_shot() -> CutsceneShot:
	var best: CutsceneShot
	for n in get_tree().get_nodes_in_group("cutscene_shot"):
		var s := n as CutsceneShot
		if s and s.is_visible_in_tree() and (best == null or s.priority > best.priority):
			best = s
	return best
