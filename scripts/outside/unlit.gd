@tool
class_name Unlit
extends Node2D
## Everything under this node is drawn at full brightness, ignoring the outside
## lighting (it draws above the Lighting node). Use for things that shine on their own:
## signs, lit windows, eyes in the dark. Add a LightSource next to it if it should
## also light up its surroundings.

const LIGHTING_Z := 100  ## z_index of the Lighting node


func _enter_tree() -> void:
	z_as_relative = false
	z_index = LIGHTING_Z + 1
