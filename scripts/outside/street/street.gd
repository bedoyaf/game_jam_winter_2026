class_name Street
extends Node2D
## The town street, shared by every act (doc/design_jakub.md, "Town layout"): ground, house fronts,
## street lamps, the hedge, the girl's window and the basement hatch. Each act's level instances
## street.tscn and adds its own NPCs, triggers, bounds and interiors on top, so a change to the
## town here shows up in every act. See scripts/outside/street/README.md.

## The girl's bedside lamp (a tentacle target; act 1's flicker signal).
@onready var bedside: Lamp = %Bedside
## The light that falls on the street when the girl's window is open.
@onready var girl_window_light: LightSource = %GirlWindowLight
## The old man's porch lamp.
@onready var porch: Lamp = %Porch
## Cover: crouch inside it to stay hidden from lights.
@onready var hedge: Control = %Hedge
