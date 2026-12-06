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
## Show the spinning tentacle spiral while the Tentacle hovers this target.
@export var show_highlight := true
## Colour of the pale rim around the (black) spiral drawing.
@export var highlight_color := Color(0.9, 0.85, 0.7, 0.85)
## The hover spiral drawing, its smallest world size, spin (radians/s) and grow/shrink time.  # filip
@export var highlight_texture: Texture2D = preload("res://content/sprites/outside/other/spiral_tentacle.png")
@export var highlight_min_size := 320.0
@export var highlight_spin := 0.5
@export var highlight_tween := 0.35
## How see-through the spiral is at full strength (1 = solid).
@export_range(0.0, 1.0, 0.05) var highlight_opacity := 0.6

## Set by the Tentacle while the mouse hovers this target within reach.
var highlighted := false:
	set = _set_highlighted


const _RIM_SHADER := preload("res://content/shaders/spiral_rim.gdshader")

var _spiral: Sprite2D
var _spiral_tween: Tween
var _spiral_scale := 1.0
static var _sizes := {}  # texture path -> drawn (non-transparent) size, measured once


func _ready() -> void:
	add_to_group(GROUP)
	set_process(false)


## Called by the Tentacle when its tip reaches this target.
func activate() -> void:
	if enabled:
		activated.emit()


func _set_highlighted(value: bool) -> void:
	if value == highlighted:
		return
	highlighted = value
	highlight_changed.emit(value)
	_show_spiral(value and show_highlight)


func _process(delta: float) -> void:
	_spiral.rotation += highlight_spin * delta


## The spiral grows in a little (and slowly turns) while hovered, then shrinks and fades away.  # filip
func _show_spiral(on: bool) -> void:
	if on and _spiral == null and highlight_texture:
		_spiral = Sprite2D.new()
		_spiral.texture = highlight_texture
		_spiral.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_spiral.z_index = 101  # over the night lighting, like the other glowing things
		_spiral.z_as_relative = false
		var mat := ShaderMaterial.new()
		mat.shader = _RIM_SHADER
		mat.set_shader_parameter("rim_color", highlight_color)
		_spiral.material = mat
		var used := _drawn_size(highlight_texture)
		_spiral_scale = maxf(hover_radius * 2.2, highlight_min_size) / maxf(maxf(used.x, used.y), 1.0)
		add_child(_spiral)
		_spiral.hide()
	if _spiral == null:
		return
	if _spiral_tween:
		_spiral_tween.kill()
	_spiral_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if on:
		if not _spiral.visible:
			_spiral.scale = Vector2.ONE * _spiral_scale * 0.7
			_spiral.modulate.a = 0.0
		_spiral.show()
		set_process(true)
		_spiral_tween.tween_property(_spiral, "scale", Vector2.ONE * _spiral_scale, highlight_tween)
		_spiral_tween.tween_property(_spiral, "modulate:a", highlight_opacity, highlight_tween)
	else:
		_spiral_tween.tween_property(_spiral, "scale", Vector2.ONE * _spiral_scale * 0.8, highlight_tween)
		_spiral_tween.tween_property(_spiral, "modulate:a", 0.0, highlight_tween)
		_spiral_tween.chain().tween_callback(func() -> void:
			_spiral.hide()
			set_process(false))


static func _drawn_size(tex: Texture2D) -> Vector2:
	if not _sizes.has(tex.resource_path):
		var img := tex.get_image()
		_sizes[tex.resource_path] = Vector2(img.get_used_rect().size) if img else tex.get_size()
	return _sizes[tex.resource_path]
