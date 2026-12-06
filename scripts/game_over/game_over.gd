extends Control
## Game over screen: a big header ("GOOD ENDING"), a short description under it,
## and "press any key" to go on. good_ending.tscn / neutral_ending.tscn /
## bad_ending.tscn are this scene with their own texts. See README.md.

## Emitted when the player presses a key, just before the scene changes.
signal continued

## The big header, shown in capitals.
@export var title := "THE END"
## A few sentences under the header.
@export_multiline var description := ""
## Where any key leads (a SceneManager name or a res:// path).
@export var next_scene := "main_menu"
## Keys are ignored this long after the screen appears, so a held key doesn't skip it.
@export_range(0.0, 5.0, 0.1, "suffix:s") var input_delay := 1.5

var _ready_time := 0.0
var _done := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%Title.text = title.to_upper()
	%Description.text = description
	%Hint.modulate.a = 0.0
	_ready_time = Time.get_ticks_msec() / 1000.0
	var tw := create_tween()
	tw.tween_interval(input_delay)
	tw.tween_property(%Hint, "modulate:a", 1.0, 0.6)


func _unhandled_input(event: InputEvent) -> void:
	if _done or Time.get_ticks_msec() / 1000.0 - _ready_time < input_delay:
		return
	var key: bool = event is InputEventKey and event.pressed and not event.is_echo()
	var button: bool = (event is InputEventMouseButton or event is InputEventJoypadButton) and event.pressed
	if key or button:
		_done = true
		continued.emit()
		SceneManager.change_scene(next_scene)
