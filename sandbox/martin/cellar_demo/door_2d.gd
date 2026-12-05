extends Node2D
## Throwaway 2D stand-in for the rest of the game (Martin's sandbox).
## Walk with the arrow keys; at the cellar door an "Enter" button appears,
## which loads the 3D cellar demo through SceneManager.

@export_file("*.tscn") var cellar_scene := "res://sandbox/martin/cellar_demo/cellar_demo.tscn"
@export var speed := 260.0

var _x := 160.0
var _enter: Button


func _ready() -> void:
	Settings.set_fullscreen(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var ui := CanvasLayer.new()
	add_child(ui)
	_enter = Button.new()
	_enter.text = "Enter"
	_enter.add_theme_font_size_override("font_size", 24)
	_enter.hide()
	_enter.pressed.connect(_on_enter)
	ui.add_child(_enter)
	var help := Label.new()
	help.text = "Left / Right arrows to walk. Click Enter at the cellar door."
	help.position = Vector2(20, 16)
	ui.add_child(help)


func _process(delta: float) -> void:
	var size := get_viewport_rect().size
	_x = clampf(_x + Input.get_axis("ui_left", "ui_right") * speed * delta, 30.0, size.x - 30.0)
	var door := _door_rect(size)
	_enter.visible = absf(_x - door.get_center().x) < door.size.x
	_enter.position = Vector2(door.get_center().x - _enter.size.x / 2, door.position.y - 60)
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	var ground := size.y * 0.78
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.08, 0.16))  # night sky
	draw_circle(Vector2(size.x * 0.15, size.y * 0.18), 40.0, Color(0.95, 0.93, 0.8))  # moon

	var house := Rect2(size.x * 0.45, ground - size.y * 0.45, size.x * 0.45, size.y * 0.45)
	draw_rect(house, Color(0.3, 0.22, 0.18))
	draw_colored_polygon(PackedVector2Array([
		house.position + Vector2(-20, 0),
		house.position + Vector2(house.size.x / 2, -size.y * 0.18),
		house.position + Vector2(house.size.x + 20, 0),
	]), Color(0.2, 0.12, 0.1))
	draw_rect(Rect2(house.position + Vector2(house.size.x * 0.7, house.size.y * 0.2), Vector2(60, 50)), Color(0.9, 0.7, 0.3))

	var door := _door_rect(size)
	draw_rect(door, Color(0.35, 0.2, 0.1))
	for i in range(1, 4):
		var x := door.position.x + door.size.x * i / 4.0
		draw_line(Vector2(x, door.position.y), Vector2(x, door.end.y), Color(0.2, 0.11, 0.05), 2.0)
	draw_circle(Vector2(door.end.x - 10, door.get_center().y), 4.0, Color(0.1, 0.1, 0.1))
	draw_string(ThemeDB.fallback_font, door.position + Vector2(4, -10), "CELLAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.9, 0.85, 0.7))

	draw_rect(Rect2(0, ground, size.x, size.y - ground), Color(0.12, 0.16, 0.1))  # grass
	draw_rect(Rect2(_x - 14, ground - 56, 28, 56), Color(0.7, 0.7, 0.85))  # player
	draw_circle(Vector2(_x, ground - 68), 12.0, Color(0.9, 0.8, 0.7))


func _door_rect(size: Vector2) -> Rect2:
	var ground := size.y * 0.78
	return Rect2(size.x * 0.55, ground - 110, 70, 110)


func _on_enter() -> void:
	_enter.disabled = true
	SceneManager.change_scene(cellar_scene)
