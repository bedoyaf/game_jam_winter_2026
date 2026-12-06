extends Node2D
## Puts a prop on a background layer: it drifts along with the camera by `depth`, so it moves slower
## than the room around it while you walk (e.g. the radio deep in the kitchen doorway). Children
## (a TentacleTarget, a light) move with it. Put it on the prop's root Node2D. See README.md.

## 0 = an ordinary prop, 0.2 = moves 20% with the camera (further back), 1 = glued to the screen.
@export_range(0.0, 1.0) var depth := 0.05

var _home := Vector2.ZERO  # global position as placed in the scene


func _ready() -> void:
	_home = global_position


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		global_position.x = _home.x + (cam.get_screen_center_position().x - _home.x) * depth
