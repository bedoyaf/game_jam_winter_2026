@tool
extends Node2D
## Parallax forest of hand-drawn tree silhouettes for the 2D outside scenes,
## behind everything or in front of everything, never lit by the outside lights.
##
## Each entry in `layers` becomes one Parallax2D that repeats sideways forever
## and scrolls at its own speed; the first layer is the furthest back. Each
## tree picks one of its layer's drawings, a random height and is mirrored at
## random. The drawing's shape (alpha) is filled with the layer colour and
## blurred by the layer's blur. Works in the editor too (tool script).
##
## Placement (see `placement` / `mask_to_sky`):
## - BACKGROUND + mask_to_sky (for the outside scenes): drawn after the
##   outside lighting, so lights never touch the trees, but only where the
##   screen showed the outside Sky colour before lighting, so every object
##   stays in front of them.
## - BACKGROUND without the mask: drawn in scene-tree order, so put the node
##   right after the sky and before everything else; lit like everything else
##   if the scene has lighting.
## - FOREGROUND: drawn above everything, including the lighting and Unlit
##   nodes, so it's never lit.

enum Placement { BACKGROUND, FOREGROUND }

const LIGHTING_Z := 100  ## z_index of the outside Lighting node (see scripts/outside/unlit.gd)
const TREE_SHADER := preload("res://scripts/parallax_trees/parallax_trees.gdshader")

## The hand-drawn trees, shared by every layer that has no textures of its own:
## silhouettes on a transparent background, trunk base at the bottom. Only the
## shape (alpha) is used; the layer colour fills it.
@export var textures: Array[Texture2D] = []:
	set(v):
		textures = v
		_queue_rebuild()
## Drawn back to front: put the furthest (slowest, palest) layer first.
@export var layers: Array[ParallaxTreeLayer] = []:
	set(v):
		for l in layers:
			if l and l.changed.is_connected(_queue_rebuild):
				l.changed.disconnect(_queue_rebuild)
		layers = v
		for l in layers:
			if l and not l.changed.is_connected(_queue_rebuild):
				l.changed.connect(_queue_rebuild)
		_queue_rebuild()
## Behind everything or in front of everything; never lit by the outside lights
## (in the background only with mask_to_sky on).
@export var placement := Placement.BACKGROUND:
	set(v):
		placement = v
		_apply_placement()
## Background only: draw just over the outside scenes' sky (the exact colour
## (0, 0, 1/255) of their Sky rect), above their lighting. Turn off in scenes
## that don't use that sky colour, or the trees won't show at all.
@export var mask_to_sky := true:
	set(v):
		mask_to_sky = v
		_apply_placement()
## One colour for the whole forest: every layer's colour is blended toward it by
## `tint_amount` (0 = each layer keeps its own colour, 1 = all trees exactly
## this colour). E.g. grey + 0.5 makes every layer greyer at once.
@export var tint := Color(0.35, 0.36, 0.4):
	set(v):
		tint = v
		_apply_colors()
@export_range(0.0, 1.0, 0.01) var tint_amount := 0.0:
	set(v):
		tint_amount = v
		_apply_colors()
## Width (world units) after which each layer repeats; make it wider than a
## zoomed-out screen so the repeat is hard to notice.
@export var repeat_width := 60000.0:
	set(v):
		repeat_width = v
		_queue_rebuild()
## Extra copies on each side, for very zoomed-out cameras.
@export_range(1, 10) var repeat_times := 3:
	set(v):
		repeat_times = v
		_queue_rebuild()
## Change for a different arrangement with the same settings.
@export var forest_seed := 1:
	set(v):
		forest_seed = v
		_queue_rebuild()

var _parallaxes: Array[Parallax2D] = []
var _materials: Array[ShaderMaterial] = []  # one per layer: colour, blur, sky mask
var _used_rects := {}  # Texture2D -> Rect2 of its non-transparent pixels
var _mip_textures := {}  # Texture2D -> the same image with mipmaps, for the cheap blur
var _rebuild_queued := false


func _ready() -> void:
	_rebuild()


func _queue_rebuild() -> void:
	if _rebuild_queued or not is_inside_tree():
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _apply_colors() -> void:
	for i in mini(_materials.size(), layers.size()):
		if layers[i]:
			_materials[i].set_shader_parameter("fill_color", layers[i].color.lerp(tint, tint_amount))


func _apply_placement() -> void:
	var masked := placement == Placement.BACKGROUND and mask_to_sky
	for m in _materials:
		m.set_shader_parameter("mask_to_sky", masked)
	for p in _parallaxes:
		if placement == Placement.FOREGROUND:
			p.z_as_relative = false
			p.z_index = LIGHTING_Z + 2  # above the lighting and Unlit (101)
		elif masked:
			p.z_as_relative = false
			p.z_index = LIGHTING_Z + 1  # after the lighting, but only over the sky
		else:
			p.z_as_relative = true  # scene-tree order decides: put the node right after the sky
			p.z_index = 0


func _rebuild() -> void:
	_rebuild_queued = false
	for p in _parallaxes:
		p.queue_free()
	_parallaxes.clear()
	_materials.clear()
	var rng := RandomNumberGenerator.new()
	for li in layers.size():
		var layer := layers[li]
		if layer == null:
			continue
		rng.seed = hash([forest_seed, li])
		var mat := ShaderMaterial.new()
		mat.shader = TREE_SHADER
		mat.set_shader_parameter("blur", layer.blur)
		_materials.append(mat)
		var par := Parallax2D.new()
		par.scroll_scale = Vector2(layer.scroll_scale, layer.vertical_scroll)
		par.repeat_size = Vector2(repeat_width, 0.0)
		par.repeat_times = repeat_times
		add_child(par)  # not owned: generated, never saved into the scene
		_parallaxes.append(par)
		var source := layer.textures if not layer.textures.is_empty() else textures
		var pool := source.filter(func(t: Texture2D) -> bool: return t != null)
		if pool.is_empty():
			continue
		var spacing := repeat_width / layer.tree_count
		for t in layer.tree_count:
			var x := (t + 0.5 + rng.randf_range(-0.5, 0.5) * layer.spacing_jitter) * spacing - repeat_width / 2.0
			var height := rng.randf_range(layer.height_min, maxf(layer.height_min, layer.height_max))
			var flip := rng.randf() < layer.flip_chance
			par.add_child(_make_tree(pool[rng.randi() % pool.size()], height, flip, layer, mat, x))
	_apply_colors()
	_apply_placement()


## One drawing as a Sprite2D whose origin is the bottom-centre of the drawn
## shape (not of the image), scaled to `height`, with room around it for the blur.
func _make_tree(tex: Texture2D, height: float, flip: bool, layer: ParallaxTreeLayer,
		mat: ShaderMaterial, x: float) -> Sprite2D:
	var used := _used_rect(tex)
	var s := height / maxf(used.size.y, 1.0)
	var pad := ceilf(layer.blur / s) + 2.0  # blur reach, in texture pixels
	var sprite := Sprite2D.new()
	sprite.texture = _mipmapped(tex) if layer.blur > 0.0 else tex
	if layer.blur > 0.0:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # the blur reads the shrunk copies
	sprite.material = mat
	sprite.centered = false
	sprite.region_enabled = true  # extends past the image so the blur isn't clipped (no padding below the base)
	sprite.region_rect = Rect2(-pad, -pad, tex.get_width() + pad * 2.0, tex.get_height() + pad)
	var foot := Vector2(used.get_center().x, used.end.y)
	sprite.offset = -(foot + Vector2(pad, pad))
	sprite.scale = Vector2(-s if flip else s, s)
	sprite.position = Vector2(x, layer.base_y)
	return sprite


func _used_rect(tex: Texture2D) -> Rect2:
	if not _used_rects.has(tex):
		var img := tex.get_image()
		_used_rects[tex] = Rect2(img.get_used_rect()) if img else Rect2(Vector2.ZERO, tex.get_size())
	return _used_rects[tex]


## The blur reads shrunk copies of the drawing (mipmaps), built once here: each read then averages
## a whole patch, so a few reads give the soft disc that would otherwise need many (cheap on weak GPUs).
func _mipmapped(tex: Texture2D) -> Texture2D:
	if not _mip_textures.has(tex):
		var img := tex.get_image()
		if img == null:
			_mip_textures[tex] = tex
		else:
			if img.is_compressed():
				img.decompress()
			if not img.has_mipmaps():
				img.generate_mipmaps()
			_mip_textures[tex] = ImageTexture.create_from_image(img)
	return _mip_textures[tex]
