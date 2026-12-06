@tool
extends Node2D
## A newspaper lying on the ground. Stand near it and press E (`interact`):
## `text` appears above it in white (over the player's head), stays `show_time` seconds, then fades.
## The origin is the ground under the paper. See README.md.

## Emitted when the player reads it (presses E in range).
signal read

enum ItemWas { REAL, FAKE }

const Story := preload("res://scripts/story/story_state.gd")

## What it says. A few sentences; wraps to `text_width`.
@export_multiline var text := "Write the article here. It is usually about three sentences long.":
	set(value):
		text = value
		if is_node_ready():
			%Text.text = text
## Seconds the text stays fully visible before it fades.
@export_range(0.5, 30.0, 0.5, "suffix:s") var show_time := 6.0
## Seconds the fade out takes.
@export_range(0.0, 5.0, 0.1, "suffix:s") var fade_time := 1.0
## Shown as "[E] …" at the bottom of the screen while the player is in range.
@export var prompt := "Read the newspaper"
## The player. Empty = the current scene's %Player (every outside level has one).
@export var player: Node2D
## How close (world units, horizontally) the player must be to read it.
@export var interact_range := 500.0

@export_group("Appears when")
## Which act's item decides whether this shows (1 book, 2 skull, 3 dog, 4 girl). 0 = always shown.
@export_range(0, 4) var after_act := 0
## Shown only if that act's REAL item or its FAKE was sacrificed to the shoggoth.
@export var item_was: ItemWas = ItemWas.REAL

var _tween: Tween


func _ready() -> void:
	%Text.text = text
	if Engine.is_editor_hint():
		return
	_check_story()
	if player == null:
		player = get_tree().current_scene.get_node_or_null("%Player") as Node2D
	%Text.modulate.a = 0.0
	%Prompt.hide()


## Hides this unless the story matches `after_act` / `item_was` (Story.brought_real).
## A level started on its own (F6) uses the story's defaults: every item real.
func _check_story() -> void:
	if after_act > 0:
		visible = Story.brought_real[after_act] == (item_was == ItemWas.REAL)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	%Prompt.visible = is_visible_in_tree() and _in_range() and %Text.modulate.a == 0.0
	if %Prompt.visible:
		%Prompt.text = "[E] " + prompt


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	if event.is_action_pressed("interact") and _in_range():
		get_viewport().set_input_as_handled()
		_show_text()


func _in_range() -> bool:
	return player != null and absf(player.global_position.x - global_position.x) <= interact_range


func _show_text() -> void:
	if _tween:
		_tween.kill()
	%Text.modulate.a = 1.0
	AudioManager.play_sfx("objects/book_take")
	read.emit()
	_tween = create_tween()
	_tween.tween_interval(show_time)
	_tween.tween_property(%Text, "modulate:a", 0.0, fade_time)
