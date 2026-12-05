@tool
class_name ShoggothEffect
extends Resource
## An emotion (temporary) or an action (permanent) of the shoggoth, started
## from a dialogue bubble with the tag [tag] and, for emotions, ended with [/tag].
##
## While it plays, its strength fades 0 -> 1 over `fade_in` (and back over
## `fade_out` when an emotion ends); every value below is applied in
## proportion to that strength. Several effects at once combine: percentages
## add up, sizes multiply, shake/rumble take the strongest, colours blend.

## The name used in bubbles: [anger] ... [/anger]. Letters, digits, _ only.
@export var tag := "emotion"
## On = action: stays for the rest of the game (also in later meetings) and
## can't be ended. Off = emotion: fades out on [/tag] or when the meeting ends.
@export var permanent := false
## Seconds to fade in (for an action: how long it takes to happen).
@export_range(0.0, 10.0, 0.1, "suffix:s") var fade_in := 2.0
## Seconds to fade out after [/tag] (emotions only).
@export_range(0.0, 10.0, 0.1, "suffix:s") var fade_out := 2.0

@export_group("Eyes")
## Absolute: 0 = still, 1 = violent shaking.
@export_range(0.0, 1.0, 0.01) var eye_shake := 0.0
## Absolute: eye scale while this plays (1 = unchanged, 1.5 = half as big again).
@export_range(0.2, 3.0, 0.05) var eye_size := 1.0
## Percent of the pit's eyes: +0.5 = half as many more open, -0.5 = half close.
@export_range(-1.0, 1.0, 0.01) var eye_count := 0.0
@export var change_eye_color := false
## Absolute: the eyes blend to this colour.
@export var eye_color := Color(1.0, 0.1, 0.05)

@export_group("Tentacles")
## Percent: +0.33 = a third more tentacles emerge, -0.25 = a quarter retract.
@export_range(-1.0, 1.0, 0.01) var tentacle_count := 0.0
## Percent: +0.3 = 30% thicker, -0.3 = 30% thinner.
@export_range(-0.9, 3.0, 0.01) var tentacle_thickness := 0.0
## Percent: +0.5 = moving 50% faster, -0.5 = half speed.
@export_range(-0.95, 3.0, 0.01) var tentacle_speed := 0.0

@export_group("Room")
## Absolute: 0 = still, 1 = the whole cellar shakes.
@export_range(0.0, 1.0, 0.01) var rumble := 0.0
