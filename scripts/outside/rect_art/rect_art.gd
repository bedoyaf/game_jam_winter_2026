@tool
class_name RectArt
extends Node2D
## Draws a sprite over its parent Control's rect (a ColorRect placeholder: bush, gravestone...).
## The drawn part of `texture` is scaled to the rect's height (keeping its shape), stands on the
## rect's bottom edge, and repeats across the width until the rect is covered. Make the parent
## ColorRect transparent; it keeps its size, groups and role (e.g. cover). See README.md.

## The drawing. Only its non-transparent part is used, so big empty canvases are fine.
@export var texture: Texture2D:
	set(v): texture = v; queue_redraw()
## Height of the art relative to the rect's height (1 = exactly the rect).
@export_range(0.1, 3.0, 0.05) var height_scale := 1.0:
	set(v): height_scale = v; queue_redraw()
## How far (world units) the art sinks below the rect's bottom edge, so it stands in the ground
## instead of on its very edge (which looks like floating). The rect (cover) doesn't move.
@export var sink := 60.0:
	set(v): sink = v; queue_redraw()
## Off = one copy, centred, even if the rect is wider (a single armchair).
@export var repeat := true:
	set(v): repeat = v; queue_redraw()
## Mirror every other copy, so a row doesn't look copy-pasted.
@export var flip_alternate := true:
	set(v): flip_alternate = v; queue_redraw()
## Part of the texture to draw (canvas px). Empty = its non-transparent part. Give several state
## drawings on one canvas (hatch closed / open...) the same region so they line up when swapped.
@export var region := Rect2():
	set(v): region = v; queue_redraw()
## Where a single copy sits across the rect: 0 = left edge, 0.5 = centre, 1 = right edge.
@export_range(0.0, 1.0, 0.05) var align := 0.5:
	set(v): align = v; queue_redraw()

static var _used := {}  # texture path -> drawn rect, measured once


func _ready() -> void:
	var parent := get_parent() as Control
	if parent and not parent.resized.is_connected(queue_redraw):
		parent.resized.connect(queue_redraw)


func _draw() -> void:
	var parent := get_parent() as Control
	if texture == null or parent == null:
		return
	var src := region if region.has_area() else _drawn_rect(texture)
	var size := parent.size
	var h := size.y * height_scale
	var w := src.size.x * h / src.size.y
	var n := maxi(1, ceili(size.x / w - 0.05)) if repeat else 1
	var step := 0.0 if n == 1 else (size.x - w) / float(n - 1)
	var x0 := (size.x - w) * align if n == 1 else 0.0
	for i in n:
		var flip := flip_alternate and i % 2 == 1
		var x := x0 + step * i
		if flip:  # mirrored in place (a negative rect width would draw it one width further right)
			draw_set_transform(Vector2(x + w, 0.0), 0.0, Vector2(-1.0, 1.0))
			draw_texture_rect_region(texture, Rect2(0.0, size.y + sink - h, w, h), src)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect_region(texture, Rect2(x, size.y + sink - h, w, h), src)


## Where the (first) copy of the drawing is, in global coordinates. Lets code find a spot in
## the art, e.g. a door at 70 % of a house's width.  # martin
func drawn_rect() -> Rect2:
	var parent := get_parent() as Control
	if texture == null or parent == null:
		return Rect2(global_position, Vector2.ZERO)
	var src := region if region.has_area() else _drawn_rect(texture)
	var size := parent.size
	var h := size.y * height_scale
	var w := src.size.x * h / src.size.y
	var n := maxi(1, ceili(size.x / w - 0.05)) if repeat else 1
	var x0 := (size.x - w) * align if n == 1 else 0.0
	var local := Rect2(x0, size.y + sink - h, w, h)
	var xf := get_global_transform()
	return Rect2(xf * local.position, xf.basis_xform(local.size))


static func _drawn_rect(tex: Texture2D) -> Rect2:
	var key := tex.resource_path
	if not _used.has(key):
		var img := tex.get_image()
		_used[key] = Rect2(img.get_used_rect()) if img else Rect2(Vector2.ZERO, tex.get_size())
	return _used[key]
