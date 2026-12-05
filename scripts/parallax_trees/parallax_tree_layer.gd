@tool
class_name ParallaxTreeLayer
extends Resource
## Settings for one layer of ParallaxTrees: which tree drawings it uses, how
## fast it scrolls, its colour, blur, and how the trees vary in size and
## orientation. Every change emits `changed`, so ParallaxTrees rebuilds (also
## in the editor).

## Optional: drawings for this layer only. Leave empty to use
## ParallaxTrees.textures (the shared set). Each tree picks one at random.
@export var textures: Array[Texture2D] = []:
	set(v):
		textures = v
		emit_changed()
## Silhouette colour of every tree on this layer (blended toward ParallaxTrees.tint by tint_amount).
@export var color := Color(0.05, 0.05, 0.07):
	set(v):
		color = v
		emit_changed()
## Horizontal scroll speed relative to the camera: 1 = moves with the world,
## 0 = fixed to the screen. Smaller = further away.
@export_range(0.0, 1.0, 0.01) var scroll_scale := 0.5:
	set(v):
		scroll_scale = v
		emit_changed()
## Vertical scroll speed. 1 keeps the trees standing on the horizon when the camera moves up/down.
@export_range(0.0, 1.0, 0.01) var vertical_scroll := 1.0:
	set(v):
		vertical_scroll = v
		emit_changed()
## Out-of-focus blur, in world units. 0 = sharp.
@export_range(0.0, 1500.0, 5.0) var blur := 0.0:
	set(v):
		blur = v
		emit_changed()
## Where the tree bases sit, relative to the ParallaxTrees node (world units, +y = down).
@export var base_y := 0.0:
	set(v):
		base_y = v
		emit_changed()
@export_range(1, 64) var tree_count := 12:
	set(v):
		tree_count = v
		emit_changed()
## 0 = evenly spaced, 1 = very irregular gaps.
@export_range(0.0, 1.0, 0.01) var spacing_jitter := 0.6:
	set(v):
		spacing_jitter = v
		emit_changed()

@export_group("Variation")
## Each tree's height is picked between these (world units).
@export var height_min := 3500.0:
	set(v):
		height_min = v
		emit_changed()
@export var height_max := 7000.0:
	set(v):
		height_max = v
		emit_changed()
## Chance that a tree is drawn mirrored.
@export_range(0.0, 1.0, 0.01) var flip_chance := 0.5:
	set(v):
		flip_chance = v
		emit_changed()
