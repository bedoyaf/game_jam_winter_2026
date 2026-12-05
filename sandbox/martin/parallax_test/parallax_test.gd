extends Node2D
## Test scene for the ParallaxTrees prefab (Martin's sandbox): a foggy sky, a
## black ground and a camera that pans by itself. Left/Right arrows pan
## manually, Up/Down zoom.

@export var pan_speed := 3000.0  # world units per second when panning by itself
@export var auto_pan := true

@onready var _camera: Camera2D = %Camera


func _process(delta: float) -> void:
	var dir := Input.get_axis("ui_left", "ui_right")
	if dir != 0.0:
		auto_pan = false
	var speed := pan_speed if auto_pan else pan_speed * 2.0 * dir
	_camera.position.x += speed * delta
	var zoom := Input.get_axis("ui_down", "ui_up")
	if zoom != 0.0:
		_camera.zoom *= 1.0 + zoom * delta
