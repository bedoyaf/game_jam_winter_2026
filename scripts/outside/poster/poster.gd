@tool
extends Node2D
## A paper poster nailed to a small wooden pole (e.g. "MISSING DOG").
## The origin is where the pole meets the ground. Set the texts in the
## Inspector; they show in the editor too. See README.md.

enum ItemWas { REAL, FAKE }

const Story := preload("res://scripts/story/story_state.gd")

## The big line at the top.
@export var headline := "MISSING DOG":
	set(value):
		headline = value
		_apply()
## The smaller text under it, one fact per line.
@export_multiline var details := "Small black terrier, Buddy\nNO COLLAR\n\nLast seen: Near the park, Dec 12\nAge: 12":
	set(value):
		details = value
		_apply()

@export_group("Appears when")
## Which act's item decides whether this shows (1 book, 2 skull, 3 dog, 4 girl). 0 = always shown.
@export_range(0, 4) var after_act := 0
## Shown only if that act's REAL item or its FAKE was sacrificed to the shoggoth.
@export var item_was: ItemWas = ItemWas.REAL


func _ready() -> void:
	_apply()
	if not Engine.is_editor_hint():
		_check_story()


## Hides this unless the story matches `after_act` / `item_was` (Story.brought_real).
## A level started on its own (F6) uses the story's defaults: every item real.
func _check_story() -> void:
	if after_act > 0:
		visible = Story.brought_real[after_act] == (item_was == ItemWas.REAL)


func _apply() -> void:
	if not is_node_ready():
		return
	%Headline.text = headline
	%Details.text = details
