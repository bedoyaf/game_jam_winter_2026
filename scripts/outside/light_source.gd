@tool
class_name LightSource
extends Node2D
## A light for the outside lighting pass (see outside_lighting.gd).
## Add it anywhere in the level (or as the root of a prop scene like the street lamp).
## Spot lights point down; rotate the node to aim them.
## Shadows come from LightOccluder2D nodes.

enum Type { POINT, SPOT }

@export var type := Type.POINT
@export var enabled := true
@export var color := Color.WHITE                           ## tints what it lights (the world itself stays gray)
@export_range(0.0, 20.0, 0.05) var energy := 3.0           ## brightness
@export var light_range := 6400.0                          ## distance (px) where light reaches zero
@export var falloff_radius := 960.0                        ## smaller = bright core that drops off faster

@export_group("Spot")
@export_range(0.0, 180.0) var inner_angle := 15.0          ## degrees from the aim direction at full brightness
@export_range(0.0, 180.0) var outer_angle := 45.0          ## degrees where it fades to `leak`
@export_range(0.0, 1.0) var leak := 0.04                   ## light escaping outside the cone

@export_group("Shadows")
@export var casts_shadows := true                          ## off = cheaper, light passes through everything
@export_range(1.0, 30.0) var shadow_sharpness := 7.0       ## higher = harder shadow edges

@export_group("Glow")
@export_range(0.0, 1.0) var fog := 0.1                     ## visible light in the air (beam)
@export_range(0.0, 3.0) var glow := 0.8                    ## small bright core at the source
@export var glow_size := 128.0                             ## px
@export_range(0.0, 1.0) var halo := 0.1                    ## wide soft sphere around the source
@export var halo_size := 960.0                             ## px

@export_group("Flicker")
@export_range(0.0, 1.0) var flicker := 0.0                 ## 0 = steady, 1 = can dip to black
@export var flicker_speed := 8.0

var _phase := randf() * 100.0


func _enter_tree() -> void:
	add_to_group("light")


## Energy right now, including flicker.
func current_energy(time: float) -> float:
	if flicker <= 0.0:
		return energy
	var t := time * flicker_speed + _phase
	var n := (sin(t) + 0.5 * sin(t * 2.3 + 1.7) + 0.25 * sin(t * 5.1 + 4.0)) / 1.75  # -1..1
	return energy * (1.0 - flicker * (0.5 + 0.5 * n))


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()


# Editor-only outline of the range / cone, to help placing lights.
func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(1, 1, 0.4, 0.35)
	if type == Type.POINT:
		draw_arc(Vector2.ZERO, light_range, 0.0, TAU, 64, c, -1.0)
	else:
		var a := deg_to_rad(outer_angle)
		var down := PI * 0.5
		draw_line(Vector2.ZERO, Vector2.from_angle(down - a) * light_range, c, -1.0)
		draw_line(Vector2.ZERO, Vector2.from_angle(down + a) * light_range, c, -1.0)
		draw_arc(Vector2.ZERO, light_range, down - a, down + a, 32, c, -1.0)
