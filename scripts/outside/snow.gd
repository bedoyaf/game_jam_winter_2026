@tool
class_name Snow
extends Node2D
## Falling snow made of GPU particles. Edit everything in the Inspector.
## Flakes spawn above the visible area (editor view or game camera) and fall through the
## world; they stay in place in the world when the camera moves.
## Add your own flake shapes in `textures` (each texture gets its own emitter).
## Snow is lit by the outside lighting unless `unlit` is on.

const DRAW_SHADER := preload("res://content/shaders/snow_particle.gdshader")
## Default flake: the drawn part of this image (it sits small in the middle of a big canvas).
const SNOWFLAKE := preload("res://content/particles/snowflake.png")
const LIGHTING_Z := 100  ## z_index of the Lighting node

@export var enabled := true:
	set(v): enabled = v; visible = v; _dirty = true
@export var unlit := false                                   ## on = always bright, ignores lighting
@export var color := Color(0.95, 0.95, 0.95):                ## alpha = opacity
	set(v): color = v; _dirty = true

@export_group("Shapes")
## Flake textures (white shapes on transparent work best). Empty = the drawn snowflake.
@export var textures: Array[Texture2D] = []:
	set(v): textures = v; _dirty = true

@export_group("Amount")
@export_range(10, 5000) var amount := 400:                   ## flakes alive at once (all shapes together)
	set(v): amount = v; _dirty = true

@export_group("Flakes")
@export_range(1.0, 1024.0) var size := 80.0:                   ## world units (px)
	set(v): size = v; _dirty = true
@export_range(0.0, 1.0) var size_variation := 0.5:
	set(v): size_variation = v; _dirty = true
@export_range(0.0, 720.0) var spin := 60.0:                  ## max degrees per second
	set(v): spin = v; _dirty = true

@export_group("Motion")
@export var fall_speed := 560.0:                             ## px/s
	set(v): fall_speed = v; _dirty = true
@export_range(0.0, 0.9) var speed_variation := 0.4:          ## how much fall speed differs between flakes
	set(v): speed_variation = v; _dirty = true
@export var wind := 128.0:                                   ## px/s, negative = left
	set(v): wind = v; _dirty = true
@export_range(0.0, 45.0) var spread := 10.0:                 ## degrees; random variation of each flake's falling direction
	set(v): spread = v; _dirty = true

@export_group("Ground")
@export var ground_y := 0.0:                                 ## world y where flakes fade out
	set(v): ground_y = v; _dirty = true
@export var ground_fade := 320.0:                            ## px; 0 = snow also over the ground
	set(v): ground_fade = v; _dirty = true

@export_group("Area")
@export var margin := 3200.0:                                ## px spawned beyond the view edges, so moving the camera shows no gaps
	set(v): margin = v; _dirty = true

var _dirty := true
var _view_size := Vector2.ZERO  # view size the emitters are built for (with headroom)
var _emitters: Array[GPUParticles2D] = []
static var _default_texture: Texture2D  # shared by every Snow node, built once


func _process(_delta: float) -> void:
	z_as_relative = false
	z_index = LIGHTING_Z + 1 if unlit else LIGHTING_Z - 1

	var view := _visible_world_rect()
	# Follow the view: the emitter sits just above its top edge, centered.
	global_position = Vector2(view.get_center().x, view.position.y - 320.0)
	# Rebuilding restarts every flake (with a full preprocess), so only rebuild when the view
	# outgrows the built area or gets much smaller, never on every frame of a camera zoom.
	var outgrown := view.size.x > _view_size.x or view.size.y > _view_size.y
	var much_smaller := view.size.x < _view_size.x * 0.4
	if _dirty or outgrown or much_smaller:
		_view_size = view.size * 1.5  # headroom, so a slow zoom out doesn't rebuild again at once
		_dirty = false
		_rebuild()


func _rebuild() -> void:
	for e in _emitters:
		e.queue_free()
	_emitters.clear()
	if not enabled:
		return

	var shapes: Array[Texture2D] = textures.filter(func(t): return t != null)
	if shapes.is_empty():
		shapes = [_get_default_texture()]

	var half_w := _view_size.x * 0.5 + margin
	var height := _view_size.y + margin + 640.0
	var slowest := maxf(fall_speed * (1.0 - speed_variation), 1.0)
	var lifetime := height / slowest

	for tex in shapes:
		var e := GPUParticles2D.new()
		e.texture = tex
		e.amount = maxi(1, amount / shapes.size())
		e.lifetime = lifetime
		e.preprocess = lifetime          # screen is already full of snow at start
		e.local_coords = false           # flakes stay in the world when the emitter moves
		e.visibility_rect = Rect2(-half_w, -320.0, half_w * 2.0, height + 640.0)
		e.process_material = _make_process_material(tex, half_w)
		var draw := ShaderMaterial.new()
		draw.shader = DRAW_SHADER
		draw.set_shader_parameter("ground_y", ground_y)
		draw.set_shader_parameter("ground_fade", ground_fade)
		e.material = draw
		add_child(e)  # not owned by the scene, so it is never saved into the .tscn
		_emitters.append(e)


func _make_process_material(tex: Texture2D, half_w: float) -> ParticleProcessMaterial:
	var pm := ParticleProcessMaterial.new()
	pm.particle_flag_disable_z = true
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(half_w, 160.0, 0.0)
	pm.gravity = Vector3.ZERO

	var vel := Vector2(wind, fall_speed)
	pm.direction = Vector3(vel.x, vel.y, 0.0).normalized()
	pm.spread = spread
	pm.initial_velocity_min = vel.length() * (1.0 - speed_variation)
	pm.initial_velocity_max = vel.length() * (1.0 + speed_variation)

	var px := float(maxi(tex.get_width(), tex.get_height()))
	pm.scale_min = size * (1.0 - size_variation) / px
	pm.scale_max = size * (1.0 + size_variation) / px
	pm.angle_min = -180.0
	pm.angle_max = 180.0
	pm.angular_velocity_min = -spin
	pm.angular_velocity_max = spin

	# Fade in at spawn and out at the end of life.
	var fade := Gradient.new()
	fade.set_color(0, Color(color, 0.0))
	fade.set_color(1, Color(color, 0.0))
	fade.add_point(0.05, color)
	fade.add_point(0.95, color)
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	return pm


func _get_default_texture() -> Texture2D:
	if _default_texture == null:
		# A real cropped texture (particles ignore an AtlasTexture's region and would draw
		# the whole 2560x1600 canvas per flake).
		var img := SNOWFLAKE.get_image()
		if img.is_compressed():
			img.decompress()
		_default_texture = ImageTexture.create_from_image(img.get_region(img.get_used_rect()))
	return _default_texture


# Visible area in world coordinates (editor view or game camera).
func _visible_world_rect() -> Rect2:
	var vp := get_viewport()
	var to_screen := vp.get_global_canvas_transform() * vp.get_canvas_transform()
	return to_screen.affine_inverse() * vp.get_visible_rect()
