extends Node3D
## Cellar + shoggoth ATMOSPHERE DEMO (Martin's sandbox, throwaway).
##
## The whole cellar is built in code in _ready() from the @export values below,
## so cellar_demo.tscn is just this script. Tweak the exports in the Inspector,
## then press F6 (changes apply on the next run, not live in the editor).
## Floor, walls, ceiling, stair treads, landing, door and the broken planks use
## `plank_model`, stretched to fit. Everything else is still placeholder
## primitives. All wood uses wood.gdshader; switch `wood_style` live from the
## Remote inspector while running, or press T in game to cycle the styles.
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
enum WoodStyle { OLD_OAK, FRESH_PINE, DARK_WALNUT, WEATHERED_GREY, DAMP_ROT }

const WALL := 0.3  # wall thickness
const BOARD := 0.05  # plank thickness
const WOOD_SHADER := preload("res://sandbox/martin/cellar_demo/wood.gdshader")
## Shader uniforms per style (see wood.gdshader). "name" is only for the on-screen label.
const WOOD_STYLES := {
	WoodStyle.OLD_OAK: {
		"name": "Old oak", "light_color": Color(0.55, 0.38, 0.22), "dark_color": Color(0.3, 0.19, 0.1),
		"ring_frequency": 9.0, "ring_distortion": 0.6, "grain_strength": 0.35, "plank_variation": 0.3,
		"rot_amount": 0.0, "roughness_value": 0.85,
	},
	WoodStyle.FRESH_PINE: {
		"name": "Fresh pine", "light_color": Color(0.86, 0.66, 0.4), "dark_color": Color(0.62, 0.4, 0.2),
		"ring_frequency": 5.0, "ring_distortion": 0.8, "grain_strength": 0.2, "plank_variation": 0.2,
		"rot_amount": 0.0, "roughness_value": 0.7,
	},
	WoodStyle.DARK_WALNUT: {
		"name": "Dark walnut", "light_color": Color(0.33, 0.2, 0.12), "dark_color": Color(0.13, 0.07, 0.04),
		"ring_frequency": 7.0, "ring_distortion": 0.5, "grain_strength": 0.3, "plank_variation": 0.25,
		"rot_amount": 0.0, "roughness_value": 0.6,
	},
	WoodStyle.WEATHERED_GREY: {
		"name": "Weathered grey", "light_color": Color(0.56, 0.53, 0.48), "dark_color": Color(0.26, 0.24, 0.22),
		"ring_frequency": 6.0, "ring_distortion": 0.9, "grain_strength": 0.6, "plank_variation": 0.35,
		"rot_amount": 0.0, "roughness_value": 0.95,
	},
	WoodStyle.DAMP_ROT: {
		"name": "Damp rot", "light_color": Color(0.34, 0.28, 0.18), "dark_color": Color(0.12, 0.1, 0.06),
		"ring_frequency": 8.0, "ring_distortion": 0.7, "grain_strength": 0.4, "plank_variation": 0.4,
		"rot_amount": 0.8, "roughness_value": 0.55,
	},
}

@export_group("Look")
## Can be changed while the game runs (Remote inspector, or T in game).
@export var wood_style := WoodStyle.OLD_OAK:
	set(value):
		wood_style = value
		if is_node_ready():
			_apply_wood_style()
## 0 = plank lit with the model's own normals, 1 = lit as if flat (no stripes
## from the dents). Can be changed while the game runs (Remote inspector).
@export_range(0.0, 1.0, 0.05) var normal_flatten := 1.0:
	set(value):
		normal_flatten = value
		for mat in _wood_mats:
			mat.set_shader_parameter("normal_flatten", value)
## Any scene with a MeshInstance3D; its mesh is normalised to a unit plank
## (longest side = length, shortest = thickness) and stretched to fit.
## Leave empty to use plain boxes.
@export var plank_model: PackedScene = preload("res://content/models/cellar/plank.glb")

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

@export_group("Tentacle motion")
## Rigged tentacle: one bone chain, straight along +Y, base at the origin.
@export var tentacle_model: PackedScene = preload("res://content/models/cellar/tentacle.glb")
# Everything below is read every frame, so it can be tuned live (Remote inspector).
@export_range(0.2, 3.0, 0.05) var tentacle_thickness := 1.0  # x the model's radius
@export_range(0.0, 720.0, 5.0, "suffix:°") var curl := 300.0  # total bend, mostly near the tip
@export_range(0.5, 6.0, 0.1) var curl_focus := 2.5  # higher = curl only at the very tip
@export_range(0.0, 1.0, 0.05) var curl_breathing := 0.35  # slow curling/uncurling
@export_range(0.0, 4.0, 0.05) var curl_spiral := 1.2  # how much the curl twists into 3D
@export_range(0.0, 180.0, 1.0, "suffix:°") var wave := 70.0  # side-to-side motion along the length
@export_range(0.0, 4.0, 0.05) var wave_speed := 0.8
@export_range(0.2, 4.0, 0.1) var waves_along := 1.3  # wave count along one tentacle
@export_range(0.0, 2.0, 0.05) var twist_speed := 0.2  # how fast the curl direction rotates
@export_range(0.0, 80.0, 1.0, "suffix:°") var lean := 25.0  # tilt away from straight up
@export_range(0.0, 1.0, 0.05) var reach := 0.3  # bend toward the player
@export_range(0.0, 1.0, 0.05) var variance := 0.5  # how differently each tentacle moves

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

var _wood_mats: Array[ShaderMaterial] = []
var _wood_floor: ShaderMaterial
var _wood_wall: ShaderMaterial
var _wood_ceiling: ShaderMaterial
var _wood_dark: ShaderMaterial
var _wood_door: ShaderMaterial
var _wood_crate: ShaderMaterial
var _unit_box: BoxMesh
var _plank_mesh: Mesh
var _black: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _tent_mat: StandardMaterial3D
var _tentacle_len := 2.0  # model size, measured in _build_tentacles()
var _tentacle_radius := 0.12
var _curl_w := PackedFloat32Array()  # per-bone share of the curl (sums to 1)
var _wave_w := PackedFloat32Array()  # per-bone share of the waves (sums to 1)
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
	_apply_wood_style()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show_prompt("WASD to move, mouse to look, T to change the wood", 5.0)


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
	if event.is_action_pressed("cycle_wood"):
		wood_style = ((wood_style + 1) % WoodStyle.size()) as WoodStyle
		return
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


## Poses every tentacle's bone chain. Each bone gets a share of: the curl
## (weighted toward the tip), two travelling waves, and a slowly rotating bend
## direction that turns the curl into a 3D spiral. The first bone also leans
## and reaches toward the player. Growing = rising out of the floor + uncurling.
func _update_tentacles() -> void:
	if _tentacles.is_empty():
		return
	var cam_pos := _cam.global_position
	var curl_rad := deg_to_rad(curl)
	var wave_rad := deg_to_rad(wave)
	_update_bone_weights((_tentacles[0].bones as Array).size())
	for tent in _tentacles:
		var g := smoothstep(0.0, 1.0, clampf((_tent_amt - tent.delay) / 0.5, 0.0, 1.0))
		tent.grow = g
		var root: Node3D = tent.root
		root.visible = g > 0.001
		if tent.hole:
			(tent.hole as MeshInstance3D).visible = root.visible
		if not root.visible:
			continue
		var skel: Skeleton3D = tent.skel
		var bones: Array[int] = tent.bones
		var rests: PackedFloat32Array = tent.rests
		var r: Vector3 = tent.rand  # per-tentacle random numbers in -1..1
		var ph: float = tent.phase
		var thick: float = tent.thick * tentacle_thickness
		var length: float = tent.length
		var speed := 1.0 + r.x * variance * 0.6
		var curl_k := (1.0 + r.y * variance * 0.5) * (1.0 + (1.0 - g) * 1.5)  # curled up while emerging
		var wave_k := 1.0 + r.z * variance * 0.6
		var t_now := _time * speed

		# Size: uniform scale for thickness, bone spacing for length.
		var base: Vector3 = tent.base
		root.transform = Transform3D(Basis.from_scale(Vector3.ONE * thick), base + Vector3.UP * (-(1.0 - g) * length * 1.05))
		var stretch := length / (_tentacle_len * thick)

		# Lean (fixed per tentacle) blended toward the player.
		var up: Vector3 = (Vector3.UP.slerp(tent.lean_dir, deg_to_rad(lean * tent.lean_k) / (PI / 2))).normalized()
		var to_cam := (cam_pos - base).normalized()
		up = up.slerp(to_cam, reach * g * 0.6).normalized()
		var lean_q := Quaternion(Vector3.UP, up) if not up.is_equal_approx(Vector3.UP) else Quaternion.IDENTITY

		var breathe := 1.0 + curl_breathing * sin(t_now * 0.5 + ph * 2.0)
		var n := bones.size()
		for i in n:
			var t := float(i) / maxf(1.0, n - 1)
			var a := ph + t_now * twist_speed + t * curl_spiral * PI
			var axis1 := Vector3(cos(a), 0.0, sin(a))
			var axis2 := Vector3(-sin(a), 0.0, cos(a))
			var bend: float = curl_rad * curl_k * breathe * _curl_w[i]
			bend += wave_rad * wave_k * _wave_w[i] * sin(t_now * wave_speed * TAU * 0.35 - t * waves_along * TAU + ph)
			var bend2: float = wave_rad * 0.6 * wave_k * _wave_w[i] * sin(t_now * wave_speed * TAU * 0.25 - t * waves_along * TAU * 0.8 + ph * 1.9)
			var q := Quaternion(axis1, bend) * Quaternion(axis2, bend2)
			if i == 0:
				q = lean_q * q
			else:
				skel.set_bone_pose_position(bones[i], Vector3(0.0, rests[i] * stretch, 0.0))
			skel.set_bone_pose_rotation(bones[i], q)

		var eb: int = bones[int(n * 0.72)]
		var eye_t := 0.72
		var radius := _tentacle_radius * thick * (1.0 - 0.8 * eye_t)
		var p := skel.global_transform * skel.get_bone_global_pose(eb).origin
		tent.eye_pos = p + (cam_pos - p).normalized() * radius * 0.8
		tent.eye_size = radius * 1.2


## Per-bone shares of the curl (pushed toward the tip by curl_focus) and of the waves.
func _update_bone_weights(n: int) -> void:
	_curl_w.resize(n)
	_wave_w.resize(n)
	var curl_sum := 0.0
	var wave_sum := 0.0
	for i in n:
		var t := float(i) / maxf(1.0, n - 1)
		_curl_w[i] = pow(t, curl_focus)
		_wave_w[i] = 0.4 + t
		curl_sum += _curl_w[i]
		wave_sum += _wave_w[i]
	for i in n:
		_curl_w[i] /= maxf(curl_sum, 0.0001)
		_wave_w[i] /= wave_sum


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
		"cycle_wood": [KEY_T],
	}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


## A wood material; `tint` darkens/brightens one kind of surface, the style sets the rest.
func _wood(tint: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WOOD_SHADER
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("normal_flatten", normal_flatten)
	_wood_mats.append(mat)
	return mat


func _apply_wood_style() -> void:
	var style: Dictionary = WOOD_STYLES[wood_style]
	for mat in _wood_mats:
		for key: String in style:
			if key != "name":
				mat.set_shader_parameter(key, style[key])
	if _prompt:
		_show_prompt("Wood: %s   [T] next" % style.name, 2.5)


## Turns the plank model into a unit-sized mesh: centred, longest side along X,
## thinnest along Y, each side 1 m. Scaling an instance then gives exact sizes.
func _make_plank_mesh() -> Mesh:
	if plank_model == null:
		return _unit_box
	var root := plank_model.instantiate()
	var mi := _find_mesh_instance(root)
	if mi == null:
		push_warning("plank_model has no MeshInstance3D, using boxes")
		root.free()
		return _unit_box
	var to_root := Transform3D.IDENTITY  # the mesh's transform relative to the model root
	var n: Node = mi
	while n != root:
		to_root = (n as Node3D).transform * to_root
		n = n.get_parent()
	var box := to_root * mi.mesh.get_aabb()
	# Sort the axes: long -> X, thin -> Y, middle -> Z.
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int) -> bool: return box.size[a] > box.size[b])
	var perm := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
	perm[order[0]] = Vector3.RIGHT
	perm[order[2]] = Vector3.UP
	perm[order[1]] = Vector3.BACK
	if perm.determinant() < 0.0:
		perm[order[1]] = Vector3.FORWARD  # keep it a rotation, not a mirror
	var unit := Vector3(1.0 / box.size[order[0]], 1.0 / box.size[order[2]], 1.0 / box.size[order[1]])
	var norm := Transform3D(Basis.from_scale(unit) * perm, Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, -box.get_center()) * to_root
	var normal_basis := norm.basis.inverse().transposed()

	var out := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var arrays := mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			verts[i] = norm * verts[i]
		arrays[Mesh.ARRAY_VERTEX] = verts
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in normals.size():
				normals[i] = (normal_basis * normals[i]).normalized()
			arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = null  # the wood shader doesn't use normal maps
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	root.free()
	return out


func _find_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		return node
	for child in node.get_children():
		var found := _find_mesh_instance(child)
		if found:
			return found
	return null


## Transform that stretches the unit plank to `length` x `thick` x `width`,
## with its length along `length_axis` and its thickness along `thick_axis`.
func _plank(center: Vector3, length_axis: Vector3, thick_axis: Vector3, length: float, thick: float, width: float) -> Transform3D:
	var x := length_axis.normalized() * length
	var y := thick_axis.normalized() * thick
	var z := length_axis.cross(thick_axis).normalized() * width
	return Transform3D(Basis(x, y, z), center)


func _add_planks(xforms: Array[Transform3D], mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _plank_mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # dents shadowing each other = stripes
	add_child(mmi)


## Vertical boards along the floor line a -> b, on the wall face whose normal is `inward`.
func _board_wall(a: Vector3, b: Vector3, y0: float, height: float, inward: Vector3, out: Array[Transform3D]) -> void:
	var length := a.distance_to(b)
	if length <= 0.01 or height <= 0.01:
		return
	var dir := (b - a) / length
	var n := maxi(1, roundi(length / plank_width))
	var w := length / n
	for i in n:
		var center := a + dir * ((i + 0.5) * w) + Vector3(0, y0 + height / 2, 0) + inward * (BOARD / 2)
		out.append(_plank(center, Vector3.UP, inward, height, BOARD, w - 0.012))


func _mesh(mesh: Mesh, pos: Vector3, mat: Material, parent: Node3D = null, rot := Basis.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = Transform3D(rot, pos)
	(parent if parent else self).add_child(mi)
	return mi


## A unit box scaled to `size` (scaled, not sized, so the wood grain follows the long side).
func _box(size: Vector3, pos: Vector3, mat: Material, collide := false, rot := Basis.IDENTITY) -> MeshInstance3D:
	if collide:
		_collider(size, Transform3D(rot, pos))
	return _mesh(_unit_box, pos, mat, null, rot * Basis.from_scale(size))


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

	_wood_floor = _wood(1.0)
	_wood_wall = _wood(0.8)
	_wood_ceiling = _wood(0.6)
	_wood_dark = _wood(0.5)  # beams, joists, posts, stair bodies, backing walls
	_wood_door = _wood(0.75)
	_wood_crate = _wood(0.9)
	_unit_box = BoxMesh.new()
	_plank_mesh = _make_plank_mesh()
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
	# Solid backing walls (collision; dark wood shows through the board gaps).
	_box(Vector3(outer_w, h, WALL), Vector3(0, h / 2, _hd + WALL / 2), _wood_dark, true)
	_box(Vector3(WALL, h, outer_d), Vector3(_hw + WALL / 2, h / 2, 0), _wood_dark, true)
	_box(Vector3(WALL, h, outer_d), Vector3(-_hw - WALL / 2, h / 2, 0), _wood_dark, true)
	var side := _hw - sw + WALL  # north wall, either side of the stair opening
	for s: float in [-1.0, 1.0]:
		_box(Vector3(side, h, WALL), Vector3(s * (sw + side / 2), h / 2, -_hd - WALL / 2), _wood_dark, true)
	_box(Vector3(outer_w, 0.2, outer_d), Vector3(0, h + 0.1, 0), _wood_dark)
	_collider(Vector3(room_width, 0.2, room_depth), Transform3D(Basis.IDENTITY, Vector3(0, -0.1, 0)))

	# Plank boards on the walls and ceiling.
	var walls: Array[Transform3D] = []
	_board_wall(Vector3(-_hw, 0, _hd), Vector3(_hw, 0, _hd), 0.0, h, Vector3.FORWARD, walls)
	_board_wall(Vector3(_hw, 0, -_hd), Vector3(_hw, 0, _hd), 0.0, h, Vector3.LEFT, walls)
	_board_wall(Vector3(-_hw, 0, -_hd), Vector3(-_hw, 0, _hd), 0.0, h, Vector3.RIGHT, walls)
	_board_wall(Vector3(-_hw, 0, -_hd), Vector3(-sw, 0, -_hd), 0.0, h, Vector3.BACK, walls)
	_board_wall(Vector3(sw, 0, -_hd), Vector3(_hw, 0, -_hd), 0.0, h, Vector3.BACK, walls)
	_add_planks(walls, _wood_wall)
	var ceiling: Array[Transform3D] = []
	for row in roundi(room_depth / plank_width):
		var w := room_depth / roundi(room_depth / plank_width)
		ceiling.append(_plank(Vector3(0, h - BOARD / 2, -_hd + (row + 0.5) * w), Vector3.RIGHT, Vector3.DOWN, room_width, BOARD, w - 0.012))
	_add_planks(ceiling, _wood_ceiling)

	for z in _spread(_hd, 2.5):  # ceiling beams
		_box(Vector3(room_width, 0.22, 0.2), Vector3(0, h - 0.11, z), _wood_dark)
	var b := BOARD + 0.03  # battens sit on top of the wall boards
	for x in _spread(_hw, 2.0):  # vertical battens on the walls
		_box(Vector3(0.1, h, 0.06), Vector3(x, h / 2, _hd - b), _wood_dark)
		if absf(x) > sw + 0.1:
			_box(Vector3(0.1, h, 0.06), Vector3(x, h / 2, -_hd + b), _wood_dark)
	for z in _spread(_hd, 2.0):
		_box(Vector3(0.06, h, 0.1), Vector3(_hw - b, h / 2, z), _wood_dark)
		_box(Vector3(0.06, h, 0.1), Vector3(-_hw + b, h / 2, z), _wood_dark)
	for x: float in [-1.0, 1.0]:  # corner posts
		for z: float in [-1.0, 1.0]:
			_box(Vector3(0.22, h, 0.22), Vector3(x * (_hw - 0.11), h / 2, z * (_hd - 0.11)), _wood_dark)


func _build_floor() -> void:
	var xforms: Array[Transform3D] = []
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
			var center := Vector3((piece.x + piece.y) / 2, -BOARD / 2, z)
			xforms.append(_plank(center, Vector3.RIGHT, Vector3.UP, length, BOARD, plank_width - 0.012))
	_add_planks(xforms, _wood_floor)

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
		var broken := _mesh(_plank_mesh, outer - rot.x * 0.35, _wood_floor)
		broken.basis = rot * Basis.from_scale(Vector3(0.7, BOARD, plank_width - 0.03))
		broken.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_stairs() -> void:
	var sw := stair_width / 2.0
	var corridor_len := -_door_z - _hd
	var cz := -_hd - corridor_len / 2
	var h := maxf(_top_y + 2.3, room_height)  # corridor ceiling
	var outer_w := stair_width + WALL * 2
	for s: float in [-1.0, 1.0]:
		_box(Vector3(WALL, h, corridor_len), Vector3(s * (sw + WALL / 2), h / 2, cz), _wood_dark, true)
	_box(Vector3(outer_w, h, WALL), Vector3(0, h / 2, _door_z - WALL / 2), _wood_dark, true)
	_box(Vector3(outer_w, 0.2, corridor_len), Vector3(0, h + 0.1, cz), _wood_dark)
	if h > room_height:
		_box(Vector3(stair_width, h - room_height, WALL), Vector3(0, room_height + (h - room_height) / 2, -_hd - WALL / 2), _wood_dark)

	var walls: Array[Transform3D] = []
	_board_wall(Vector3(-sw, 0, _door_z), Vector3(-sw, 0, -_hd), 0.0, h, Vector3.RIGHT, walls)
	_board_wall(Vector3(sw, 0, _door_z), Vector3(sw, 0, -_hd), 0.0, h, Vector3.LEFT, walls)
	_board_wall(Vector3(-sw, 0, _door_z), Vector3(sw, 0, _door_z), _top_y, h - _top_y, Vector3.BACK, walls)
	_board_wall(Vector3(-sw, 0, -_hd), Vector3(sw, 0, -_hd), room_height, h - room_height, Vector3.FORWARD, walls)
	_add_planks(walls, _wood_wall)
	var ceiling: Array[Transform3D] = []
	var rows := maxi(1, roundi(corridor_len / plank_width))
	for row in rows:
		var w := corridor_len / rows
		ceiling.append(_plank(Vector3(0, h - BOARD / 2, _door_z + (row + 0.5) * w), Vector3.RIGHT, Vector3.DOWN, stair_width, BOARD, w - 0.012))
	_add_planks(ceiling, _wood_ceiling)

	var treads: Array[Transform3D] = []
	for i in step_count:
		var top := (i + 1) * step_rise
		var z := -_hd - (i + 0.5) * step_run
		_box(Vector3(stair_width, top - BOARD, step_run), Vector3(0, (top - BOARD) / 2, z), _wood_dark)
		treads.append(_plank(Vector3(0, top - BOARD / 2, z + 0.015), Vector3.RIGHT, Vector3.UP, stair_width, BOARD, step_run + 0.02))
	_box(Vector3(stair_width, _top_y - BOARD, landing_depth), Vector3(0, (_top_y - BOARD) / 2, _door_z + landing_depth / 2), _wood_dark)
	_collider(Vector3(stair_width, _top_y, landing_depth), Transform3D(Basis.IDENTITY, Vector3(0, _top_y / 2, _door_z + landing_depth / 2)))
	rows = maxi(1, roundi(landing_depth / plank_width))
	for row in rows:
		var w := landing_depth / rows
		treads.append(_plank(Vector3(0, _top_y - BOARD / 2, _door_z + (row + 0.5) * w), Vector3.RIGHT, Vector3.UP, stair_width, BOARD, w - 0.012))
	_add_planks(treads, _wood_floor)

	# Invisible ramp through the step nosings, so the CharacterBody3D can walk the stairs.
	var bottom := Vector3(0, 0, -_hd + step_run)
	var top_edge := Vector3(0, _top_y, _stairs_z0)
	var rot := Basis(Vector3.RIGHT, atan2(_top_y, bottom.z - top_edge.z))
	_collider(Vector3(stair_width, 0.2, bottom.distance_to(top_edge)), Transform3D(rot, (bottom + top_edge) / 2 - rot.y * 0.1))

	# The door you came through, and a weak lamp beside it.
	var door_w := minf(0.9, stair_width - 0.1)
	var door: Array[Transform3D] = []
	for i in 4:
		var x := -door_w / 2 + (i + 0.5) * door_w / 4
		door.append(_plank(Vector3(x, _top_y + 1.0, _door_z + BOARD + 0.03), Vector3.UP, Vector3.BACK, 2.0, 0.06, door_w / 4 - 0.008))
	_add_planks(door, _wood_door)
	_box(Vector3(door_w, 0.12, 0.04), Vector3(0, _top_y + 1.55, _door_z + BOARD + 0.08), _wood_dark)  # cross braces
	_box(Vector3(door_w, 0.12, 0.04), Vector3(0, _top_y + 0.45, _door_z + BOARD + 0.08), _wood_dark)
	_box(Vector3(0.05, 0.05, 0.08), Vector3(minf(0.33, sw - 0.15), _top_y + 1.0, _door_z + BOARD + 0.12), _black)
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
	var crate := _wood_crate
	var sx := -_hw
	var sz := _hd
	for c: Vector4 in [Vector4(0.7, 0, -0.7, 0.7), Vector4(1.55, 0, -0.6, 0.6), Vector4(0.7, 0.7, -0.7, 0.5)]:
		_box(Vector3.ONE * c.w, Vector3(sx + c.x, c.y + c.w / 2, sz + c.z), crate, true)
	_box(Vector3.ONE * 0.65, Vector3(_hw - 0.7, 0.325, -_hd + 0.8), crate, true)
	var barrel := CylinderMesh.new()  # unit size, scaled so the grain runs vertically
	barrel.top_radius = 0.5
	barrel.bottom_radius = 0.5
	barrel.height = 1.0
	for p: Vector2 in [Vector2(-0.7, -0.7), Vector2(-0.65, -1.45), Vector2(-1.45, -0.65)]:
		var pos := Vector3(_hw + p.x, 0.45, _hd + p.y)
		_mesh(barrel, pos, _wood_crate, null, Basis.from_scale(Vector3(0.64, 0.9, 0.64)))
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
	# Measure the model once; per-bone weights depend only on the bone count.
	var probe := tentacle_model.instantiate()
	var aabb := _find_mesh_instance(probe).mesh.get_aabb()
	_tentacle_len = aabb.size.y
	_tentacle_radius = maxf(aabb.size.x, aabb.size.z) / 2.0
	probe.free()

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
		var lean_dir := (Vector3(-p.x, 0, -p.y).normalized() * 0.5 + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1))).normalized()
		var length := floor_tentacle_length * _rng.randf_range(0.75, 1.25)
		_add_tentacle(Vector3(p.x, 0, p.y), lean_dir, 1.0, length, _rng.randf_range(0.75, 1.15), true)
		floor_count += 1

	for i in pit_tentacle_count:  # big ones rising out of the pit, leaning out over the floor
		var a := TAU * i / pit_tentacle_count + _rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a), 0, sin(a))
		var length := pit_tentacle_length * _rng.randf_range(0.85, 1.15)
		_add_tentacle(dir * pit_radius * 0.75 + Vector3(0, -pit_depth * 0.8, 0), dir, 1.4, length, _rng.randf_range(1.3, 1.8), false)


func _add_tentacle(base: Vector3, lean_dir: Vector3, lean_k: float, length: float, thick: float, on_floor: bool) -> void:
	var root: Node3D = tentacle_model.instantiate()
	root.visible = false
	add_child(root)
	_find_mesh_instance(root).material_override = _tent_mat
	var skel := _find_skeleton(root)
	var bones := _bone_chain(skel)
	var rests := PackedFloat32Array()
	for b in bones:
		rests.append(skel.get_bone_rest(b).origin.length())
	var hole: MeshInstance3D = null
	if on_floor:  # black splintered hole where it burst through the planks
		var disc := CylinderMesh.new()
		disc.top_radius = _tentacle_radius * thick * 2.2
		disc.bottom_radius = disc.top_radius
		disc.height = 0.01
		hole = _mesh(disc, base + Vector3(0, 0.006, 0), _black)
		hole.visible = false
	var idx := _tentacles.size()
	_tentacles.append({
		"root": root, "skel": skel, "bones": bones, "rests": rests, "hole": hole,
		"base": base, "lean_dir": lean_dir, "lean_k": lean_k, "length": length, "thick": thick,
		"phase": _rng.randf_range(0.0, TAU), "delay": _rng.randf_range(0.0, 0.5),
		"rand": Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)),
		"grow": 0.0, "eye_pos": base, "eye_size": 0.0,
	})
	if idx % 2 == 0:
		_add_eye(base, 0.0, 0.0, idx)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null


## Bone indices from the root bone to the tip (follows the first child each step).
func _bone_chain(skel: Skeleton3D) -> Array[int]:
	var chain: Array[int] = []
	var roots := skel.get_parentless_bones()
	if roots.is_empty():
		return chain
	var b := roots[0]
	while true:
		chain.append(b)
		var children := skel.get_bone_children(b)
		if children.is_empty():
			break
		b = children[0]
	return chain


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
