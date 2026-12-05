@tool
class_name DialogueTrigger
extends Node2D
## Plays a conversation from the act's dialogue JSON, placed in the editor, no code needed.
## Drop it anywhere under an outside level (OutsideLevel, street.tscn included): the level finds
## every DialogueTrigger at start and wires it up. It only holds settings; it does nothing itself.
## See scripts/dialogue_trigger/README.md.

const GROUP := "dialogue_trigger"

enum Mode {
	WALK_IN,   ## plays when the player walks into the range (once per load)
	INTERACT,  ## shows `prompt`; plays when the player presses interact near it
}

## Conversation id in the level's JSON (content/dialogue/actN.json).
@export var dialogue_id := ""
@export var mode := Mode.INTERACT:
	set(v): mode = v; queue_redraw()
## Interact prompt (INTERACT mode), e.g. "Talk to her".
@export var prompt := "Talk"
## WALK_IN: half the width of the range, world units, around this node's x.
@export var half_width := 800.0:
	set(v): half_width = v; queue_redraw()

@export_group("Conditions")
## Only active while this flag is set (empty = always).
@export var requires_flag := ""
## Not active while this flag is set (empty = never blocked).
@export var blocked_by_flag := ""
## Set this flag when the conversation has played to the end (chain conversations with it).
@export var sets_flag := ""

@export_group("Speaker bubble")
## Optional: show `speaker_name`'s bubbles over this node (NPCs in the level already have one).
@export var speaker: Node2D
@export var speaker_name := ""
## Bubble height above `speaker`, world units.
@export var bubble_height := 1100.0


func _enter_tree() -> void:
	add_to_group(GROUP)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(0.4, 0.8, 1.0, 0.8)
	draw_circle(Vector2.ZERO, 60.0, c)
	if mode == Mode.WALK_IN:
		draw_rect(Rect2(-half_width, -2000.0, half_width * 2.0, 2000.0), c, false, -1.0)
