extends Node3D
## Cellar + shoggoth ATMOSPHERE DEMO (Martin's sandbox, throwaway).
##
## The whole cellar is built in code in _ready() from the @export values below,
## so cellar_demo.tscn is just this script. Tweak the exports in the Inspector,
## then press F6 (changes apply on the next run, not live in the editor).
## All visible geometry is placeholder primitives, to be swapped for hand-made
## models later.
## Flow: spawn behind the door -> walk down the stairs -> approach the pit ->
## light dies, eyes + tentacles -> dialog -> "Sacrifice item" -> light returns,
## tentacles recede -> walk back up -> [E] at the door -> exit_scene.
##
## Layout: the room is centred on the origin, floor at y = 0. The stairs leave
## through the middle of the north wall (-Z) and climb towards -Z to the door.

signal revealed
signal sacrificed(item: String)
signal exited

enum State { EXPLORE, REVEAL, DIALOG, CHOICE, CALMING, CALM, LEAVING }

const WALL := 0.3  # wall thickness
const SEGMENTS := 32  # spheres per tentacle

@export_group("Room")
@export_range(4.0, 30.0, 0.5, "suffix:m") var room_width := 10.0  # along X
@export_range(4.0, 30.0, 0.5, "suffix:m") var room_depth := 10.0  # along Z
@export_range(2.2, 8.0, 0.1, "suffix:m") var room_height := 3.0
@export_range(0.1, 0.5, 0.01, "suffix:m") var plank_width := 0.25

@export_group("Stairs")
@export_range(2, 30) var step_count := 10
@export_range(0.1, 0.4, 0.01, "suffix:m") var step_rise := 0.25
@export_range(0.15, 0.6, 0.01, "suffix:m") var step_run := 0.3
@export_range(0.8, 3.0, 0.1, "suffix:m") var stair_width := 1.4
@export_range(0.8, 4.0, 0.1, "suffix:m") var landing_depth := 1.3  # flat bit behind the door

@export_group("Pit")
@export_range(0.5, 4.0, 0.1, "suffix:m") var pit_radius := 1.9
@export_range(0.0, 0.8, 0.05, "suffix:m") var pit_raggedness := 0.35  # how uneven the broken plank ends are
@export_range(0.5, 6.0, 0.1, "suffix:m") var pit_depth := 2.2  # how deep the eyes/tentacles start
@export_range(0, 20) var broken_plank_count := 6
@export_range(1.0, 10.0, 0.1, "suffix:m") var trigger_radius := 3.6  # distance from the pit centre that starts the scare

@export_group("Chandelier")
@export_range(0.2, 2.0, 0.05, "suffix:m") var chandelier_drop := 0.65  # below the ceiling
@export_range(0.15, 1.5, 0.05, "suffix:m") var chandelier_radius := 0.45
@export_range(0, 16) var candle_count := 6
@export var light_color := Color(1.0, 0.72, 0.4)
@export_range(0.0, 8.0, 0.1) var light_energy := 2.2
@export_range(2.0, 30.0, 0.5, "suffix:m") var light_range := 9.0

@export_group("Shoggoth")
@export var eye_color := Color(1.0, 0.75, 0.1)
@export_range(0, 60) var pit_eye_count := 16
@export_range(0, 40) var floor_tentacle_count := 12
@export_range(0, 20) var pit_tentacle_count := 7
@export_range(0.5, 5.0, 0.1, "suffix:m") var floor_tentacle_length := 2.1
@export_range(0.5, 6.0, 0.1, "suffix:m") var pit_tentacle_length := 3.2

@export_group("Atmosphere")
@export_range(0.0, 1.0, 0.01) var ambient_lit := 0.22  # ambient light while the chandelier burns
@export_range(0.0, 0.2, 0.005) var ambient_dark := 0.01  # ambient light after it dies
@export_range(0.0, 0.2, 0.005) var fog_density := 0.04

@export_group("Player")
@export_range(0.5, 6.0, 0.1, "suffix:m/s") var walk_speed := 2.2
@export_range(1.0, 2.0, 0.05, "suffix:m") var eye_height := 1.6
@export var mouse_sensitivity := 0.0025

@export_group("Story")
@export_file("*.tscn") var exit_scene := "res://sandbox/martin/cellar_demo/door_2d.tscn"
@export var item_name := "item"
@export var lines := PackedStringArray([
	"...",
	"Small one. You walk upon my roof.",
	"All who come down the steps bring something.",
	"All who go back up leave it behind.",
	"GIVE.",
])

var _state := State.EXPLORE
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _light := 1.0  # chandelier, 0..1
var _eye_amt := 0.0  # pit eyes, 0..1 (tweened)
var _tent_amt := 0.0  # tentacles, 0..1 (tweened)
var _shake := 0.0
var _prompt_time := 0.0

# Derived layout, computed from the exports in _ready().
var _hw := 0.0  # half room width
var _hd := 0.0  # half room depth
var _top_y := 0.0  # landing height
var _stairs_z0 := 0.0  # where the stairs meet the landing
var _door_z := 0.0  # the door wall

var _player: CharacterBody3D
var _head: Node3D
var _cam: Camera3D
var _env: Environment
var _static: StaticBody3D
var _chandelier: Node3D
var _chandelier_light: OmniLight3D
var _stair_light: OmniLight3D
var _pit_light: OmniLight3D
var _flames: Array[MeshInstance3D] = []
var _eyes: Array[Dictionary] = []
var _tentacles: Array[Dictionary] = []

var _wood_floor: StandardMaterial3D
var _wood_wall: StandardMaterial3D
var _wood_dark: StandardMaterial3D
var _black: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _tent_mat: StandardMaterial3D
var _sphere: SphereMesh

var _panel: PanelContainer
var _text: Label
var _hint: Label
var _button: Button
var _prompt: Label
var _line := 0
var _type_tween: Tween


func _ready() -> void:
	_rng.seed = 2026  # same layout every run
	_hw = room_width / 2.0
	_hd = room_depth / 2.0
	_top_y = (step_count + 1) * step_rise
	_stairs_z0 = -_hd - step_count * step_run
	_door_z = _stairs_z0 - landing_depth
	_ensure_actions()
	_build_environment()
	_build_room()
	_build_floor()
	_build_stairs()
	_build_props()
	_build_chandelier()
	_build_pit()
	_build_tentacles()
	_build_player()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show_prompt("WASD to move, mouse to look", 5.0)


func _process(delta: float) -> void:
	_time += delta
	_update_lights()
	_update_tentacles()
	_update_eyes()
	_shake = move_toward(_shake, 0.0, delta * 0.5)
	_cam.h_offset = randf_range(-1.0, 1.0) * _shake * 0.05
	_cam.v_offset = randf_range(-1.0, 1.0) * _shake * 0.05
	var sway := 1.0 + _shake * 6.0
	_chandelier.rotation = Vector3(sin(_time * 0.7) * 0.02, 0.0, sin(_time * 0.53) * 0.025) * sway

	if _prompt_time > 0.0:
		_prompt_time -= delta
		if _prompt_time <= 0.0:
			_prompt.text = ""

	match _state:
		State.EXPLORE:
			var p := _player.global_position
			if p.y < 0.5 and Vector2(p.x, p.z).length() < trigger_radius:
				_reveal()
		State.CALM:
			if _at_door():
				_show_prompt("[E] Leave the cellar", 0.1)


func _physics_process(delta: float) -> void:
	var dir := Vector3.ZERO
	if _state == State.EXPLORE or _state == State.CALM:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		dir = _player.transform.basis * Vector3(input.x, 0.0, input.y)
	_player.velocity.x = dir.x * walk_speed
	_player.velocity.z = dir.z * walk_speed
	if not _player.is_on_floor():
		_player.velocity.y -= 9.8 * delta
	_player.move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var is_click := click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	if _state == State.DIALOG:
		if is_click or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
			_advance_dialog()
		return
	if _state == State.CHOICE:
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif is_click and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_player.rotate_y(-motion.relative.x * mouse_sensitivity)
		_head.rotation.x = clampf(_head.rotation.x - motion.relative.y * mouse_sensitivity, -1.4, 1.4)
	elif event.is_action_pressed("interact") and _state == State.CALM and _at_door():
		_leave()


# --- story beats -------------------------------------------------------------

func _reveal() -> void:
	_state = State.REVEAL
	_prompt.text = ""
	# Don't sprout a tentacle right inside the player.
	var p := _player.global_position
	for tent in _tentacles:
		var b: Vector3 = tent.base
		if Vector2(b.x - p.x, b.z - p.z).length() < 1.3:
			tent.delay = 99.0
	await _flicker([0.4, 1.0, 0.2, 0.9, 0.05, 0.7, 0.0, 0.3, 0.0])
	await _wait(1.0)
	var tw := create_tween()
	tw.tween_property(self, "_eye_amt", 1.0, 2.5)
	await _wait(1.5)
	_shake = 0.6
	tw = create_tween()
	tw.tween_property(self, "_tent_amt", 1.0, 3.5)
	await tw.finished
	revealed.emit()
	await _wait(0.8)
	_start_dialog()


func _start_dialog() -> void:
	_state = State.DIALOG
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_line = 0
	_hint.show()
	_panel.show()
	_show_line()


func _show_line() -> void:
	_text.text = lines[_line]
	_text.visible_ratio = 0.0
	if _type_tween:
		_type_tween.kill()
	_type_tween = create_tween()
	_type_tween.tween_property(_text, "visible_ratio", 1.0, 0.04 * lines[_line].length())


func _advance_dialog() -> void:
	if _type_tween and _type_tween.is_running():
		_type_tween.kill()
		_text.visible_ratio = 1.0
		return
	_line += 1
	if _line < lines.size():
		_show_line()
	else:
		_state = State.CHOICE
		_hint.hide()
		_button.show()


func _on_sacrifice() -> void:
	_state = State.CALMING
	_button.hide()
	_panel.hide()
	sacrificed.emit(item_name)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_shake = 1.2
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_eye_amt", 0.0, 1.2)
	tw.tween_property(self, "_tent_amt", 0.0, 3.0).set_delay(0.5)
	await _wait(2.0)
	await _flicker([0.3, 0.0, 0.6, 0.1, 0.8, 0.4, 1.0])
	if tw.is_running():
		await tw.finished
	_state = State.CALM
	_show_prompt("Climb back up the stairs.", 4.0)


func _leave() -> void:
	_state = State.LEAVING
	_prompt.text = ""
	exited.emit()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if exit_scene != "":
		SceneManager.change_scene(exit_scene)


func _flicker(pattern: Array) -> void:
	for v: float in pattern:
		_light = v
		await _wait(randf_range(0.05, 0.2))


func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds).timeout


func _at_door() -> bool:
	var p := _player.global_position
	return p.z < _door_z + 1.0 and p.y > _top_y - 0.3


func _show_prompt(text: String, seconds: float) -> void:
	_prompt.text = text
	_prompt_time = seconds


# --- per-frame animation -----------------------------------------------------

func _update_lights() -> void:
	var flicker := 0.93 + 0.07 * sin(_time * 13.0) * sin(_time * 7.3)
	_chandelier_light.light_energy = light_energy * _light * flicker
	for f in _flames:
		f.visible = _light > 0.3
	_stair_light.light_energy = 0.7 * (0.3 + 0.7 * _light)
	_env.ambient_light_energy = lerpf(ambient_dark, ambient_lit, _light)
	_pit_light.light_energy = 0.9 * maxf(_eye_amt, _tent_amt) * (1.0 - 0.7 * _light)


func _update_tentacles() -> void:
	var cam_pos := _cam.global_position
	var eye_seg := int(SEGMENTS * 0.8)
	for tent in _tentacles:
		var g := smoothstep(0.0, 1.0, clampf((_tent_amt - tent.delay) / 0.5, 0.0, 1.0))
		tent.grow = g
		var mmi: MultiMeshInstance3D = tent.mmi
		mmi.visible = g > 0.001
		if tent.hole:
			(tent.hole as MeshInstance3D).visible = mmi.visible
		if not mmi.visible:
			continue
		var mm: MultiMesh = tent.mm
		var base: Vector3 = tent.base
		var lean: Vector3 = tent.lean
		var side: Vector3 = tent.side
		var length: float = tent.length * g
		var r0: float = tent.radius
		var ph: float = tent.phase
		for i in SEGMENTS:
			var u := float(i) / (SEGMENTS - 1)
			var t := 1.0 - pow(1.0 - u, 1.8)  # segments bunch up towards the thin tip
			var pos := (base + Vector3.UP * (t * length)
				+ lean * (t * t * length * 0.5 + sin(_time * 1.1 + ph * 1.7 + t * 3.0) * 0.25 * t * g)
				+ side * (sin(_time * 1.6 + ph + t * 5.0) * 0.4 * t * g))
			var r := lerpf(r0, r0 * 0.18, t) * (0.3 + 0.7 * g)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * r), pos))
			if i == eye_seg:
				tent.eye_pos = pos + (cam_pos - pos).normalized() * r * 0.7
				tent.eye_size = r * 1.1


func _update_eyes() -> void:
	var cam_pos := _cam.global_position
	for e in _eyes:
		var pivot: Node3D = e.pivot
		var ball: Node3D = e.ball
		var amt: float
		var size: float = e.size
		var t: int = e.tentacle
		if t < 0:
			amt = clampf((_eye_amt - e.delay) / 0.4, 0.0, 1.0)
		else:
			var tent: Dictionary = _tentacles[t]
			amt = clampf((tent.grow - 0.6) / 0.4, 0.0, 1.0)
			size = tent.eye_size
			pivot.position = tent.eye_pos
		ball.visible = amt > 0.001
		if not ball.visible:
			continue
		var blink := 0.08 if fmod(_time + e.phase, e.period) < 0.14 else 1.0
		var s := size * smoothstep(0.0, 1.0, amt)
		ball.scale = Vector3(s, s * blink, s)
		if pivot.global_position.distance_squared_to(cam_pos) > 0.01:
			pivot.look_at(cam_pos)


# --- building the cellar -----------------------------------------------------

func _ensure_actions() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"interact": [KEY_E],
	}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func _wood(color: Color, grain: Vector3, use_vertex_color := false) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 0.03
	noise.fractal_octaves = 4
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.45, 0.45, 0.45))
	ramp.set_color(1, Color.WHITE)
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	tex.color_ramp = ramp
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = tex
	mat.roughness = 0.9
	mat.uv1_triplanar = true
	mat.uv1_scale = grain  # stretch the noise along one axis -> wood grain
	mat.vertex_color_use_as_albedo = use_vertex_color
	return mat


func _mesh(mesh: Mesh, pos: Vector3, mat: Material, parent: Node3D = null, rot := Basis.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = Transform3D(rot, pos)
	(parent if parent else self).add_child(mi)
	return mi


func _box(size: Vector3, pos: Vector3, mat: Material, collide := false, rot := Basis.IDENTITY) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	if collide:
		_collider(size, Transform3D(rot, pos))
	return _mesh(mesh, pos, mat, null, rot)


func _collider(size: Vector3, xform: Transform3D) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xform
	_static.add_child(cs)


## Evenly spaced positions across [-half, half], about `spacing` apart, ends excluded.
func _spread(half: float, spacing: float) -> Array[float]:
	var out: Array[float] = []
	var n := maxi(1, roundi(half * 2.0 / spacing))
	for i in n:
		out.append(-half + (i + 0.5) * half * 2.0 / n)
	return out


func _build_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color.BLACK
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.4, 0.33, 0.25)
	_env.ambient_light_energy = ambient_lit
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 1.0
	_env.glow_bloom = 0.05
	_env.fog_enabled = fog_density > 0.0
	_env.fog_light_color = Color(0.06, 0.05, 0.04)
	_env.fog_density = fog_density
	_env.fog_sky_affect = 0.0  # keep the pit pitch black
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)

	_static = StaticBody3D.new()
	add_child(_static)

	_wood_floor = _wood(Color(0.62, 0.43, 0.26), Vector3(0.4, 1.0, 3.0), true)
	_wood_wall = _wood(Color(0.42, 0.3, 0.2), Vector3(2.0, 0.3, 2.0))
	_wood_dark = _wood(Color(0.26, 0.18, 0.12), Vector3(0.5, 0.5, 0.5))
	_black = StandardMaterial3D.new()
	_black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_black.albedo_color = Color.BLACK
	_sphere = SphereMesh.new()
	_sphere.radius = 1.0
	_sphere.height = 2.0
	_sphere.radial_segments = 12
	_sphere.rings = 6


func _build_room() -> void:
	var h := room_height
	var sw := stair_width / 2.0
	var outer_w := room_width + WALL * 2.0
	var outer_d := room_depth + WALL * 2.0
	_box(Vector3(outer_w, h, WALL), Vector3(0, h / 2, _hd + WALL / 2), _wood_wall, true)
	_box(Vector3(WALL, h, outer_d), Vector3(_hw + WALL / 2, h / 2, 0), _wood_wall, true)
	_box(Vector3(WALL, h, outer_d), Vector3(-_hw - WALL / 2, h / 2, 0), _wood_wall, true)
	var side := _hw - sw + WALL  # north wall, either side of the stair opening
	for s: float in [-1.0, 1.0]:
		_box(Vector3(side, h, WALL), Vector3(s * (sw + side / 2), h / 2, -_hd - WALL / 2), _wood_wall, true)
	_box(Vector3(outer_w, 0.2, outer_d), Vector3(0, h + 0.1, 0), _wood_dark)
	_collider(Vector3(room_width, 0.2, room_depth), Transform3D(Basis.IDENTITY, Vector3(0, -0.1, 0)))

	for z in _spread(_hd, 2.5):  # ceiling beams
		_box(Vector3(room_width, 0.22, 0.2), Vector3(0, h - 0.11, z), _wood_dark)
	for x in _spread(_hw, 1.0):  # vertical battens on the walls
		_box(Vector3(0.1, h, 0.05), Vector3(x, h / 2, _hd - 0.025), _wood_dark)
		if absf(x) > sw + 0.1:
			_box(Vector3(0.1, h, 0.05), Vector3(x, h / 2, -_hd + 0.025), _wood_dark)
	for z in _spread(_hd, 1.0):
		_box(Vector3(0.05, h, 0.1), Vector3(_hw - 0.025, h / 2, z), _wood_dark)
		_box(Vector3(0.05, h, 0.1), Vector3(-_hw + 0.025, h / 2, z), _wood_dark)
	for x: float in [-1.0, 1.0]:  # corner posts
		for z: float in [-1.0, 1.0]:
			_box(Vector3(0.22, h, 0.22), Vector3(x * (_hw - 0.11), h / 2, z * (_hd - 0.11)), _wood_dark)


func _build_floor() -> void:
	var xforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for row in int(room_depth / plank_width):
		var z := -_hd + (row + 0.5) * plank_width
		var pieces: Array[Vector2] = []  # (x0, x1)
		if absf(z) < pit_radius + 0.25:
			var w := sqrt(maxf(0.0, pit_radius * pit_radius - z * z))
			pieces.append(Vector2(-_hw, -w - _rng.randf_range(0.0, pit_raggedness)))
			pieces.append(Vector2(w + _rng.randf_range(0.0, pit_raggedness), _hw))
		else:
			var seam := _rng.randf_range(-_hw * 0.6, _hw * 0.6)
			pieces.append(Vector2(-_hw, seam - 0.005))
			pieces.append(Vector2(seam + 0.005, _hw))
		for piece in pieces:
			var length := piece.y - piece.x
			if length <= 0.0:
				continue
			xforms.append(Transform3D(Basis.from_scale(Vector3(length, 1, 1)), Vector3((piece.x + piece.y) / 2, -0.025, z)))
			var v := _rng.randf_range(0.75, 1.1)
			colors.append(Color(v, v * _rng.randf_range(0.93, 1.0), v * 0.95))

	var plank := BoxMesh.new()
	plank.size = Vector3(1, 0.05, plank_width - 0.012)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = plank
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _wood_floor
	add_child(mmi)

	# Joists under the floor; the ones crossing the pit are snapped.
	var r := pit_radius + 0.15
	for x in _spread(_hw, 2.5):
		if absf(x) < r:
			var d := sqrt(r * r - x * x)
			_box(Vector3(0.16, 0.3, _hd - d), Vector3(x, -0.2, -(_hd + d) / 2), _wood_dark)
			_box(Vector3(0.16, 0.3, _hd - d), Vector3(x, -0.2, (_hd + d) / 2), _wood_dark)
		else:
			_box(Vector3(0.16, 0.3, room_depth), Vector3(x, -0.2, 0), _wood_dark)

	# Broken planks dangling into the pit.
	for i in broken_plank_count:
		var a := _rng.randf_range(0.0, TAU)
		var radial := Vector3(cos(a), 0, sin(a))
		var rot := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, _rng.randf_range(0.35, 0.9))
		var outer := radial * pit_radius + Vector3(0, -0.03, 0)
		_box(Vector3(0.7, 0.05, plank_width - 0.03), outer - rot.x * 0.35, _wood_floor, false, rot)


func _build_stairs() -> void:
	var sw := stair_width / 2.0
	var corridor_len := -_door_z - _hd
	var cz := -_hd - corridor_len / 2
	var h := maxf(_top_y + 2.3, room_height)  # corridor ceiling
	var outer_w := stair_width + WALL * 2
	for s: float in [-1.0, 1.0]:
		_box(Vector3(WALL, h, corridor_len), Vector3(s * (sw + WALL / 2), h / 2, cz), _wood_wall, true)
	_box(Vector3(outer_w, h, WALL), Vector3(0, h / 2, _door_z - WALL / 2), _wood_wall, true)
	_box(Vector3(outer_w, 0.2, corridor_len), Vector3(0, h + 0.1, cz), _wood_dark)
	if h > room_height:
		_box(Vector3(stair_width, h - room_height, WALL), Vector3(0, room_height + (h - room_height) / 2, -_hd - WALL / 2), _wood_wall)

	for i in step_count:
		var top := (i + 1) * step_rise
		var z := -_hd - (i + 0.5) * step_run
		_box(Vector3(stair_width, top - 0.04, step_run), Vector3(0, (top - 0.04) / 2, z), _wood_dark)
		_box(Vector3(stair_width, 0.04, step_run + 0.03), Vector3(0, top - 0.02, z + 0.015), _wood_floor)
	_box(Vector3(stair_width, _top_y, landing_depth), Vector3(0, _top_y / 2, _door_z + landing_depth / 2), _wood_dark, true)

	# Invisible ramp through the step nosings, so the CharacterBody3D can walk the stairs.
	var bottom := Vector3(0, 0, -_hd + step_run)
	var top_edge := Vector3(0, _top_y, _stairs_z0)
	var rot := Basis(Vector3.RIGHT, atan2(_top_y, bottom.z - top_edge.z))
	_collider(Vector3(stair_width, 0.2, bottom.distance_to(top_edge)), Transform3D(rot, (bottom + top_edge) / 2 - rot.y * 0.1))

	# The door you came through, and a weak lamp beside it.
	var door := _wood(Color(0.3, 0.17, 0.09), Vector3(0.3, 2.0, 0.3))
	_box(Vector3(minf(0.9, stair_width - 0.1), 2.0, 0.06), Vector3(0, _top_y + 1.0, _door_z + 0.03), door)
	_box(Vector3(0.05, 0.05, 0.08), Vector3(minf(0.33, sw - 0.15), _top_y + 1.0, _door_z + 0.1), _black)
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.7, 0.35)
	bulb_mat.emission_energy_multiplier = 3.0
	var bulb := _mesh(_sphere, Vector3(sw - 0.1, _top_y + 1.9, _door_z + 0.5), bulb_mat)
	bulb.scale = Vector3.ONE * 0.05
	_stair_light = OmniLight3D.new()
	_stair_light.position = Vector3(sw - 0.25, _top_y + 1.85, _door_z + 0.5)
	_stair_light.light_color = Color(1.0, 0.72, 0.42)
	_stair_light.omni_range = 5.0
	add_child(_stair_light)


func _build_props() -> void:
	# Corner clutter, placed relative to the south corners so it follows the room size.
	var crate := _wood(Color(0.5, 0.36, 0.22), Vector3(1, 1, 1))
	var sx := -_hw
	var sz := _hd
	for c: Vector4 in [Vector4(0.7, 0, -0.7, 0.7), Vector4(1.55, 0, -0.6, 0.6), Vector4(0.7, 0.7, -0.7, 0.5)]:
		_box(Vector3.ONE * c.w, Vector3(sx + c.x, c.y + c.w / 2, sz + c.z), crate, true)
	_box(Vector3.ONE * 0.65, Vector3(_hw - 0.7, 0.325, -_hd + 0.8), crate, true)
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.32
	barrel.bottom_radius = 0.32
	barrel.height = 0.9
	for p: Vector2 in [Vector2(-0.7, -0.7), Vector2(-0.65, -1.45), Vector2(-1.45, -0.65)]:
		var pos := Vector3(_hw + p.x, 0.45, _hd + p.y)
		_mesh(barrel, pos, _wood_wall)
		_collider(Vector3(0.64, 0.9, 0.64), Transform3D(Basis.IDENTITY, pos))


func _build_chandelier() -> void:
	_chandelier = Node3D.new()
	_chandelier.position = Vector3(0, room_height, 0)  # pivot at the ceiling so it can sway
	add_child(_chandelier)
	var ring_y := -chandelier_drop
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.08, 0.07, 0.06)
	iron.metallic = 0.6
	iron.roughness = 0.5
	var chain := CylinderMesh.new()
	chain.top_radius = 0.015
	chain.bottom_radius = 0.015
	chain.height = chandelier_drop
	_mesh(chain, Vector3(0, ring_y / 2, 0), iron, _chandelier)
	var ring := TorusMesh.new()
	ring.inner_radius = chandelier_radius - 0.03
	ring.outer_radius = chandelier_radius + 0.03
	_mesh(ring, Vector3(0, ring_y, 0), iron, _chandelier)
	var spoke := BoxMesh.new()
	spoke.size = Vector3(chandelier_radius * 2, 0.03, 0.03)
	_mesh(spoke, Vector3(0, ring_y, 0), iron, _chandelier)
	_mesh(spoke, Vector3(0, ring_y, 0), iron, _chandelier, Basis(Vector3.UP, PI / 2))

	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color(0.9, 0.85, 0.7)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.6, 0.2)
	flame_mat.emission_enabled = true
	flame_mat.emission = light_color
	flame_mat.emission_energy_multiplier = 6.0
	var candle := CylinderMesh.new()
	candle.top_radius = 0.025
	candle.bottom_radius = 0.025
	candle.height = 0.14
	for i in candle_count:
		var a := TAU * i / candle_count
		var p := Vector3(cos(a) * chandelier_radius, ring_y, sin(a) * chandelier_radius)
		_mesh(candle, p + Vector3(0, 0.08, 0), wax, _chandelier)
		var flame := _mesh(_sphere, p + Vector3(0, 0.18, 0), flame_mat, _chandelier)
		flame.scale = Vector3(0.022, 0.04, 0.022)
		_flames.append(flame)

	_chandelier_light = OmniLight3D.new()
	_chandelier_light.position = Vector3(0, ring_y + 0.15, 0)
	_chandelier_light.light_color = light_color
	_chandelier_light.omni_range = light_range
	_chandelier_light.shadow_enabled = true
	_chandelier.add_child(_chandelier_light)


func _build_pit() -> void:
	var blocker := CylinderShape3D.new()  # you can't walk into the pit
	blocker.radius = pit_radius + 0.15
	blocker.height = room_height + pit_depth
	var cs := CollisionShape3D.new()
	cs.shape = blocker
	cs.position = Vector3(0, (room_height - pit_depth) / 2, 0)
	_static.add_child(cs)

	_pit_light = OmniLight3D.new()  # sickly glow from the pit once it wakes
	_pit_light.position = Vector3(0, 0.2, 0)
	_pit_light.light_color = Color(0.75, 0.8, 0.3)
	_pit_light.omni_range = pit_radius + 4.0
	_pit_light.light_energy = 0.0
	add_child(_pit_light)

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = eye_color
	_eye_mat.emission_enabled = true
	_eye_mat.emission = eye_color
	_eye_mat.emission_energy_multiplier = 4.0

	for i in pit_eye_count:
		var big := i < 2  # the first two are the huge deep ones
		var p := _rand_in_disk(pit_radius * (0.5 if big else 0.85))
		var size := _rng.randf_range(0.3, 0.42) if big else _rng.randf_range(0.07, 0.2)
		var y := _rng.randf_range(-pit_depth, -pit_depth * 0.7) if big else _rng.randf_range(-pit_depth * 0.7, -0.35)
		_add_eye(Vector3(p.x, y, p.y), size, _rng.randf_range(0.0, 0.6), -1)


func _add_eye(pos: Vector3, size: float, delay: float, tentacle: int) -> void:
	var pivot := Node3D.new()  # turns to face the camera
	pivot.position = pos
	add_child(pivot)
	var ball := _mesh(_sphere, Vector3.ZERO, _eye_mat, pivot)  # scaled for size, blink
	ball.visible = false
	var pupil := _mesh(_sphere, Vector3(0, 0, -0.93), _black, ball)  # vertical slit, -Z faces the camera
	pupil.scale = Vector3(0.16, 0.75, 0.12)
	_eyes.append({
		"pivot": pivot, "ball": ball, "size": size, "delay": delay, "tentacle": tentacle,
		"phase": _rng.randf_range(0.0, 10.0), "period": _rng.randf_range(2.5, 6.0),
	})


func _build_tentacles() -> void:
	_tent_mat = StandardMaterial3D.new()
	_tent_mat.albedo_color = Color(0.07, 0.09, 0.06)
	_tent_mat.roughness = 0.3
	_tent_mat.rim_enabled = true
	_tent_mat.rim = 0.7
	_tent_mat.rim_tint = 0.3

	var tries := 0
	var floor_count := 0
	var mx := _hw - 1.1
	var mz := _hd - 1.1
	while floor_count < floor_tentacle_count and tries < floor_tentacle_count * 40:
		tries += 1
		var p := Vector2(_rng.randf_range(-mx, mx), _rng.randf_range(-mz, mz))
		if p.length() < pit_radius + 0.7:
			continue
		if absf(p.x) < stair_width / 2 + 0.7 and p.y < -_hd + 2.2:  # keep the foot of the stairs clear
			continue
		var crowded := false
		for tent in _tentacles:
			var b: Vector3 = tent.base
			if Vector2(b.x, b.z).distance_to(p) < 1.4:
				crowded = true
		if crowded:
			continue
		var lean := (Vector3(-p.x, 0, -p.y).normalized() * 0.5 + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1))).normalized()
		var length := floor_tentacle_length * _rng.randf_range(0.75, 1.25)
		_add_tentacle(Vector3(p.x, 0, p.y), lean, length, _rng.randf_range(0.09, 0.14), true)
		floor_count += 1

	for i in pit_tentacle_count:  # big ones rising out of the pit, curling over the floor
		var a := TAU * i / pit_tentacle_count + _rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a), 0, sin(a))
		var length := pit_tentacle_length * _rng.randf_range(0.85, 1.15)
		_add_tentacle(dir * pit_radius * 0.75 + Vector3(0, -pit_depth * 0.8, 0), dir, length, _rng.randf_range(0.15, 0.22), false)


func _add_tentacle(base: Vector3, lean: Vector3, length: float, radius: float, on_floor: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _sphere
	mm.instance_count = SEGMENTS
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _tent_mat
	mmi.visible = false
	add_child(mmi)
	var hole: MeshInstance3D = null
	if on_floor:  # black splintered hole where it burst through the planks
		var disc := CylinderMesh.new()
		disc.top_radius = radius * 2.4
		disc.bottom_radius = radius * 2.4
		disc.height = 0.01
		hole = _mesh(disc, base + Vector3(0, 0.006, 0), _black)
		hole.visible = false
	var idx := _tentacles.size()
	_tentacles.append({
		"mm": mm, "mmi": mmi, "hole": hole, "base": base, "lean": lean,
		"side": Vector3.UP.cross(lean).normalized(), "length": length, "radius": radius,
		"phase": _rng.randf_range(0.0, TAU), "delay": _rng.randf_range(0.0, 0.5),
		"grow": 0.0, "eye_pos": base, "eye_size": 0.0,
	})
	if idx % 2 == 0:
		_add_eye(base, 0.0, 0.0, idx)


func _rand_in_disk(radius: float) -> Vector2:
	var a := _rng.randf_range(0.0, TAU)
	return Vector2(cos(a), sin(a)) * sqrt(_rng.randf()) * radius


func _build_player() -> void:
	_player = CharacterBody3D.new()
	_player.floor_snap_length = 0.4
	# Steep stair settings still have to be walkable (the ramp's slope = rise / run).
	_player.floor_max_angle = maxf(deg_to_rad(45.0), atan2(step_rise, step_run) + deg_to_rad(5.0))
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = eye_height + 0.15
	var cs := CollisionShape3D.new()
	cs.shape = cap
	cs.position.y = cap.height / 2
	_player.add_child(cs)
	_head = Node3D.new()
	_head.position.y = eye_height
	_player.add_child(_head)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.05
	_head.add_child(_cam)
	_player.position = Vector3(0, _top_y + 0.05, _door_z + minf(0.6, landing_depth / 2))
	_player.rotation.y = PI  # face down the stairs (+Z)
	add_child(_player)
	_cam.make_current()


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.15
	_panel.anchor_right = 0.85
	_panel.anchor_top = 0.7
	_panel.anchor_bottom = 0.93
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.8)
	sb.border_color = Color(0.55, 0.45, 0.1)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(20)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.hide()
	ui.add_child(_panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_size_override("font_size", 28)
	_text.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	box.add_child(_text)
	_hint = Label.new()
	_hint.text = "click / space"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	box.add_child(_hint)

	_button = Button.new()
	_button.text = "Sacrifice %s" % item_name
	_button.anchor_left = 0.5
	_button.anchor_right = 0.5
	_button.anchor_top = 0.5
	_button.anchor_bottom = 0.5
	_button.offset_left = -140
	_button.offset_right = 140
	_button.offset_top = -28
	_button.offset_bottom = 28
	_button.add_theme_font_size_override("font_size", 26)
	_button.hide()
	_button.pressed.connect(_on_sacrifice)
	ui.add_child(_button)

	_prompt = Label.new()
	_prompt.anchor_right = 1.0
	_prompt.anchor_top = 0.6
	_prompt.anchor_bottom = 0.66
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_theme_font_size_override("font_size", 22)
	_prompt.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	ui.add_child(_prompt)
