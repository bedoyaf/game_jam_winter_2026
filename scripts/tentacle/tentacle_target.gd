class_name TentacleTarget
extends Node2D
## Drop-in component that lets the Tentacle use its parent (lamp, radio, TV...).
##
## Instance scenes/tentacle/tentacle_target.tscn as a child of your prefab and
## react to the signal in your prefab's script:
##     %TentacleTarget.activated.connect(_on_tentacle_activated)
## The Tentacle finds targets through the "tentacle_targets" group.

signal activated
signal highlight_changed(is_highlighted: bool)

const GROUP := &"tentacle_targets"

## How close (px) the mouse must be to this node to hover it.
@export var hover_radius := 24.0
## Disabled targets can't be highlighted or used.
@export var enabled := true
## Draw a ring while the Tentacle hovers this target.
@export var show_highlight := true
@export var highlight_color := Color(1.0, 0.85, 0.4, 0.8)

## Set by the Tentacle while the mouse hovers this target within reach.
var highlighted := false:
	set = _set_highlighted


func _ready() -> void:
	add_to_group(GROUP)


## Called by the Tentacle when its tip reaches this target.
func activate() -> void:
	if enabled:
		activated.emit()


func _set_highlighted(value: bool) -> void:
	if value == highlighted:
		return
	highlighted = value
	highlight_changed.emit(value)
	queue_redraw()


func _draw() -> void:
	if highlighted and show_highlight:
		draw_arc(Vector2.ZERO, hover_radius, 0.0, TAU, 32, highlight_color, 2.0)
