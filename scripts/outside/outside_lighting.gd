@tool
extends Node2D
## Night lighting for the outside scene; works in the editor and in game.
## Draws one rect (with the lighting shader as material) over whatever is visible:
## the editor view while editing, the camera view while playing.
## Lights are LightSource nodes (group "light"); shadows come from LightOccluder2D nodes.
## The exact color (0, 0, 1/255) is treated as sky (see the Sky rect in the scene).
## Things under an Unlit node draw above this and are not affected.

const MAX_LIGHTS := 16  ## must match MAX_LIGHTS in outside_lighting.gdshader

@export var ground_y := 0.0  ## world y of the ground surface; light fades below it
## Resolution of the shadow SDF (game only). The default 50% is ~20 world units per texel at the
## outside zoom: coarse enough that thin, moving shapes (the running player) get rough edges.
## Lower it if the web build is slow.
@export var sdf_scale: Viewport.SDFScale = Viewport.SDF_SCALE_100_PERCENT


const AIR_SHADER := preload("res://content/shaders/outside_lighting_air.gdshader")
## The air pass (the lights' glow over the sky) draws after the parallax trees (z 101), so the
## glow sits in front of them. See content/shaders/outside_lighting_air.gdshader.
const AIR_Z := 102

var _air: Node2D


func _ready() -> void:
	if not Engine.is_editor_hint():
		get_viewport().sdf_scale = sdf_scale
	_air = Node2D.new()
	_air.z_as_relative = false
	_air.z_index = AIR_Z
	var air_mat := ShaderMaterial.new()
	air_mat.shader = AIR_SHADER
	_air.material = air_mat
	_air.draw.connect(_draw_air)
	add_child(_air)  # not owned, so never saved into the scene


func _process(_delta: float) -> void:
	var mat := material as ShaderMaterial
	if mat == null:
		return
	var vp := get_viewport()
	var to_screen := _world_to_screen(vp)
	var size := vp.get_visible_rect().size
	var view := to_screen.affine_inverse() * vp.get_visible_rect()
	var time := Time.get_ticks_msec() / 1000.0
	var px := to_screen.get_scale().x  # screen px per world unit

	var a := PackedVector4Array()  # screen uv, aim direction
	var b := PackedVector4Array()  # energy, range, falloff radius, shadow sharpness (0 = none)
	var c := PackedVector4Array()  # cos inner, cos outer, leak, fog
	var d := PackedVector4Array()  # glow, glow size, halo, halo size
	var e := PackedVector4Array()  # color rgb, unused
	for node in get_tree().get_nodes_in_group("light"):
		var l := node as LightSource
		if l == null or not l.enabled or not l.is_visible_in_tree() or a.size() >= MAX_LIGHTS:
			continue
		var reach := maxf(l.light_range, l.halo_size * 4.0)
		if not view.grow(reach).has_point(l.global_position):
			continue  # can't affect anything on screen
		var uv := (to_screen * l.global_position) / size
		var aim := Vector2.DOWN.rotated(l.global_rotation)
		a.append(Vector4(uv.x, uv.y, aim.x, aim.y))
		b.append(Vector4(l.current_energy(time), l.light_range, l.falloff_radius,
				l.shadow_sharpness if l.casts_shadows else 0.0))
		if l.type == LightSource.Type.SPOT:
			c.append(Vector4(cos(deg_to_rad(l.inner_angle)), cos(deg_to_rad(l.outer_angle)), l.leak, l.fog))
		else:
			c.append(Vector4(-2.0, -3.0, 1.0, l.fog))  # cone test always passes
		d.append(Vector4(l.glow, l.glow_size, l.halo, l.halo_size))
		e.append(Vector4(l.color.r, l.color.g, l.color.b, 0.0))

	var count := a.size()
	for arr in [a, b, c, d, e]:
		arr.resize(MAX_LIGHTS)
	mat.set_shader_parameter("light_count", count)
	mat.set_shader_parameter("px_per_unit", px)
	mat.set_shader_parameter("light_a", a)
	mat.set_shader_parameter("light_b", b)
	mat.set_shader_parameter("light_c", c)
	mat.set_shader_parameter("light_d", d)
	mat.set_shader_parameter("light_e", e)
	mat.set_shader_parameter("ground_uv_y", (to_screen * Vector2(0.0, ground_y)).y / size.y)
	queue_redraw()
	if _air:
		var air_mat := _air.material as ShaderMaterial
		for u in mat.shader.get_shader_uniform_list():  # same lights and look as the main pass
			air_mat.set_shader_parameter(u.name, mat.get_shader_parameter(u.name))
		_air.queue_redraw()


func _draw() -> void:
	# Cover exactly the visible area, expressed in this node's local space.
	var vp := get_viewport()
	var visible_world := _world_to_screen(vp).affine_inverse() * vp.get_visible_rect()
	draw_set_transform_matrix(get_global_transform().affine_inverse())
	draw_rect(visible_world.grow(2.0), Color.WHITE)


func _draw_air() -> void:
	var vp := get_viewport()
	var visible_world := _world_to_screen(vp).affine_inverse() * vp.get_visible_rect()
	_air.draw_set_transform_matrix(_air.get_global_transform().affine_inverse())
	_air.draw_rect(visible_world.grow(2.0), Color.WHITE)


# The editor pans/zooms with global_canvas_transform, a game camera with canvas_transform.
func _world_to_screen(vp: Viewport) -> Transform2D:
	return vp.get_global_canvas_transform() * vp.get_canvas_transform()
