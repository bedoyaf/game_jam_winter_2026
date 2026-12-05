extends Node2D
## Act 1 prototype base level. Subclasses (street.gd, house.gd) fill the world in _build().
##
## No art and no physics: the floor is y = 0, everything is drawn in _draw().
## Rule: you're CAUGHT when you're lit AND an NPC is looking at you (in range, facing you).
## Crouching inside low cover hides you from every light except ones marked ignores_cover.

const State = preload("res://sandbox/jakub/act1_proto/proto_state.gd")
const NpcScript = preload("res://sandbox/jakub/act1_proto/proto_npc.gd")
const TentacleScene = preload("res://scenes/outside/tentacle/tentacle.tscn")
const TargetScene = preload("res://scenes/outside/tentacle/tentacle_target.tscn")
const START_SCENE := "res://sandbox/jakub/act1_proto/street.tscn"

const WALK_SPEED := 170.0
const CROUCH_SPEED := 80.0
const STAND_HEIGHT := 56.0
const CROUCH_HEIGHT := 32.0
## Point of the player that is tested for light (y, from the floor).
const STAND_POINT := -48.0
const CROUCH_POINT := -24.0
const INTERACT_RANGE := 45.0
const NO_CLIP := Vector2(-100000.0, 100000.0)

## Walkable x range of the level.
var bounds := Vector2(0.0, 2000.0)
var background := Color(0.42, 0.44, 0.47)

var decor: Array = [] # {rect, color}
var covers: Array[Rect2] = []
var lights: Array = [] # {id, pos, radius, on, clip, ignores_cover}
var npcs: Array = []
var interacts: Array = [] # {x, prompt, action, enabled}
var triggers: Array = [] # {x0, x1, action, condition, fired}
var spawns := {} # id -> x
var labels: Array = [] # {pos, text}

var player: Node2D
var tentacle # tentacle.gd instance (untyped: uses its script properties)
var crouching := false
var is_lit := false

var _frozen := false
var _subs: Array = [] # [who, text]
var _sub_time := 0.0
var _flash_time := 0.0
var _hud: Label
var _sub_label: Label
var _prompt_label: Label
var _big_label: Label


## Override in levels: call the add_* helpers.
func _build() -> void:
	pass


func _ready() -> void:
	_setup_input()
	player = Node2D.new()
	player.name = "Player"
	tentacle = TentacleScene.instantiate()
	tentacle.position = Vector2(0.0, -40.0)
	tentacle.show_reach = true
	player.add_child(tentacle)
	var cam := Camera2D.new()
	cam.offset = Vector2(0.0, -150.0)
	cam.position_smoothing_enabled = true
	cam.limit_left = int(bounds.x) - 400
	cam.limit_bottom = 220
	player.add_child(cam)

	_build_ui()
	_build()
	cam.limit_left = int(bounds.x) - 400
	cam.limit_right = int(bounds.y) + 400
	add_child(player)

	if not spawns.has(State.spawn):
		State.spawn = spawns.keys()[0]
	player.position = Vector2(float(spawns[State.spawn]), 0.0)
	State.save_checkpoint(State.spawn)
	_after_spawn()


## Override for things that happen right after spawning (intro lines etc.).
func _after_spawn() -> void:
	pass


# ---------------------------------------------------------------- helpers for levels

func add_decor(rect: Rect2, color: Color) -> void:
	decor.append({"rect": rect, "color": color})


func add_label(pos: Vector2, text: String) -> void:
	labels.append({"pos": pos, "text": text})


## Low cover (hedge, desk, coats): crouch inside it to hide.
func add_cover(rect: Rect2) -> void:
	covers.append(rect)


func add_light(id: String, pos: Vector2, radius: float, on := true, clip := NO_CLIP,
		ignores_cover := false, tentacle_target := false, on_toggle := Callable()) -> Dictionary:
	var light := {"id": id, "pos": pos, "radius": radius, "on": on, "clip": clip,
			"ignores_cover": ignores_cover}
	lights.append(light)
	if tentacle_target:
		add_device(pos, _toggle_light.bind(light, on_toggle))
	return light


func set_light(light: Dictionary, on: bool) -> void:
	light["on"] = on


## Anything the tentacle can use (radio...). `action` runs when the tentacle reaches it.
func add_device(pos: Vector2, action: Callable) -> void:
	var holder := Node2D.new()
	holder.position = pos
	add_child(holder)
	var target := TargetScene.instantiate()
	holder.add_child(target)
	target.activated.connect(action)


func add_npc(npc_name: String, x: float, body_height := 70.0) -> Node2D:
	var npc = NpcScript.new()
	npc.npc_name = npc_name
	npc.position = Vector2(x, 0.0)
	npc.body_height = body_height
	npc.said.connect(say)
	add_child(npc)
	npcs.append(npc)
	return npc


func add_spawn(id: String, x: float) -> void:
	spawns[id] = x


## A spawn point that also saves when you walk past it.
func add_checkpoint(id: String, x: float) -> void:
	spawns[id] = x
	add_trigger(x - 15.0, x + 15.0, _reach_checkpoint.bind(id))


func add_interact(x: float, prompt: String, action: Callable, enabled := Callable()) -> void:
	interacts.append({"x": x, "prompt": prompt, "action": action, "enabled": enabled})


## Runs `action` once when the player walks into [x0, x1] (and `condition` is true, if given).
func add_trigger(x0: float, x1: float, action: Callable, condition := Callable()) -> void:
	triggers.append({"x0": x0, "x1": x1, "action": action, "condition": condition, "fired": false})


func say(who: String, text: String) -> void:
	_subs.append([who, text])


func goto_scene(path: String, spawn_id: String) -> void:
	_frozen = true
	State.spawn = spawn_id
	SceneManager.change_scene(path)


func freeze_with_message(text: String) -> void:
	_frozen = true
	_big_label.text = text


# ---------------------------------------------------------------- light & detection

func player_point() -> Vector2:
	return Vector2(player.position.x, CROUCH_POINT if crouching else STAND_POINT)


func in_cover(p: Vector2) -> bool:
	for r in covers:
		if r.has_point(p):
			return true
	return false


func all_lights() -> Array:
	var result := lights.duplicate()
	for npc in npcs:
		if npc.active and npc.candle_radius > 0.0:
			result.append({"pos": npc.candle_position(), "radius": npc.candle_radius, "on": true,
					"clip": npc.clip, "ignores_cover": false})
	return result


func is_point_lit(p: Vector2) -> bool:
	for light in all_lights():
		if not light["on"]:
			continue
		var clip: Vector2 = light["clip"]
		if p.x < clip.x or p.x > clip.y:
			continue
		var pos: Vector2 = light["pos"]
		if pos.distance_to(p) > float(light["radius"]):
			continue
		if not light["ignores_cover"] and in_cover(p):
			continue
		return true
	return false


func npc_sees(npc, p: Vector2) -> bool:
	if not npc.active or npc.view_range <= 0.0:
		return false
	if p.x < npc.clip.x or p.x > npc.clip.y:
		return false
	var dx: float = p.x - npc.global_position.x
	if absf(dx) > npc.view_range:
		return false
	if npc.facing != 0 and absf(dx) > 12.0 and signf(dx) != float(npc.facing):
		return false
	return true


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	_update_subtitles(delta)
	_flash_time -= delta
	tentacle.enabled = not _frozen
	if not _frozen:
		crouching = Input.is_action_pressed("proto_crouch")
		var dir := Input.get_axis("proto_left", "proto_right")
		var speed := CROUCH_SPEED if crouching else WALK_SPEED
		player.position.x = clampf(player.position.x + dir * speed * delta, bounds.x, bounds.y)
		tentacle.position.y = -24.0 if crouching else -40.0
		_check_triggers()
		var p := player_point()
		is_lit = is_point_lit(p)
		if is_lit:
			for npc in npcs:
				if npc_sees(npc, p):
					_caught(npc)
					break
	_update_hud()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("proto_restart"):
		State.reset()
		SceneManager.change_scene(START_SCENE)
		return
	if _frozen:
		return
	if event.is_action_pressed("proto_interact"):
		var it := _nearest_interact()
		if not it.is_empty():
			(it["action"] as Callable).call()


func _check_triggers() -> void:
	var x := player.position.x
	for t in triggers:
		if t["fired"] or x < t["x0"] or x > t["x1"]:
			continue
		var condition: Callable = t["condition"]
		if condition.is_valid() and not condition.call():
			continue
		t["fired"] = true
		(t["action"] as Callable).call()


func _nearest_interact() -> Dictionary:
	var best := {}
	var best_dist := INTERACT_RANGE
	for it in interacts:
		var enabled: Callable = it["enabled"]
		if enabled.is_valid() and not enabled.call():
			continue
		var dist := absf(float(it["x"]) - player.position.x)
		if dist <= best_dist:
			best = it
			best_dist = dist
	return best


func _caught(npc) -> void:
	_frozen = true
	_subs.clear()
	_sub_time = 0.0
	say(npc.npc_name, "Who's there?!")
	_big_label.text = "CAUGHT"
	await get_tree().create_timer(1.4).timeout
	State.restore_checkpoint()
	SceneManager.reload_scene()


func _reach_checkpoint(id: String) -> void:
	if State.checkpoint == id:
		return
	State.save_checkpoint(id)
	_flash_time = 1.5


func _toggle_light(light: Dictionary, on_toggle: Callable) -> void:
	light["on"] = not light["on"]
	if on_toggle.is_valid():
		on_toggle.call(light["on"])


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var span := bounds.y - bounds.x
	draw_rect(Rect2(bounds.x - 1200.0, -1200.0, span + 2400.0, 1200.0), background)
	for d in decor:
		draw_rect(d["rect"], d["color"])
	for light in all_lights():
		if light["on"]:
			_draw_glow(light["pos"], light["radius"], light["clip"])
	for light in lights:
		var c := Color(1.0, 0.93, 0.6) if light["on"] else Color(0.25, 0.25, 0.25)
		draw_rect(Rect2(light["pos"] - Vector2(6, 7), Vector2(12, 14)), c)
	# NPC view lines (debug)
	for npc in npcs:
		if not npc.active or npc.view_range <= 0.0:
			continue
		var eye: Vector2 = npc.global_position + Vector2(0.0, -npc.body_height - 9.0)
		for side in [-1, 1]:
			if npc.facing == 0 or npc.facing == side:
				draw_line(eye, eye + Vector2(side * npc.view_range, 0.0), Color(1, 0.2, 0.15, 0.35), 2.0)
	# player
	var h := CROUCH_HEIGHT if crouching else STAND_HEIGHT
	var body := Rect2(player.position.x - 10.0, -h, 20.0, h)
	draw_rect(body, Color(0, 0, 0))
	for r in covers:
		draw_rect(r, Color(0.07, 0.08, 0.07))
	if in_cover(player_point()):
		draw_rect(body, Color(1, 1, 1, 0.4), false, 1.5)
	if is_lit:
		draw_rect(body.grow(3.0), Color(1.0, 0.8, 0.2), false, 2.0)
	# floor
	draw_rect(Rect2(bounds.x - 1200.0, 0.0, span + 2400.0, 400.0), Color(0.03, 0.03, 0.03))
	for l in labels:
		draw_string(ThemeDB.fallback_font, l["pos"], l["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13,
				Color(1, 1, 1, 0.8))


## Soft glow, cut off at the light's clip range (its room walls).
func _draw_glow(center: Vector2, radius: float, clip: Vector2) -> void:
	for layer in [[1.0, 0.10], [0.75, 0.10], [0.5, 0.12], [0.25, 0.14]]:
		var pts := _glow_polygon(center, radius * float(layer[0]), clip)
		if pts.size() >= 3:
			draw_colored_polygon(pts, Color(1.0, 0.85, 0.45, float(layer[1])))


func _glow_polygon(center: Vector2, r: float, clip: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var p := center + Vector2(cos(a), sin(a)) * r
		p.x = clampf(p.x, clip.x, clip.y)
		pts.append(p)
	# Drop points in the middle of a straight clipped edge (keeps the polygon clean).
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var prev := pts[(i - 1 + n) % n]
		var cur := pts[i]
		var nxt := pts[(i + 1) % n]
		if is_equal_approx(prev.x, cur.x) and is_equal_approx(cur.x, nxt.x):
			continue
		out.append(cur)
	return out


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var vs := get_viewport().get_visible_rect().size
	_hud = _make_label(ui, 14)
	_hud.position = Vector2(12.0, 8.0)
	_sub_label = _make_label(ui, 20)
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.position = Vector2(0.0, vs.y - 110.0)
	_sub_label.size = Vector2(vs.x, 40.0)
	_prompt_label = _make_label(ui, 16)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.position = Vector2(0.0, vs.y - 60.0)
	_prompt_label.size = Vector2(vs.x, 30.0)
	_big_label = _make_label(ui, 28)
	_big_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big_label.position = Vector2(0.0, vs.y * 0.2)
	_big_label.size = Vector2(vs.x, vs.y * 0.4)


func _make_label(parent: Node, font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func _update_hud() -> void:
	var item := "nothing"
	if State.flag("has_book"):
		item = "fairy-tale book"
	elif State.flag("has_comic"):
		item = "girl's comic"
	_hud.text = "A/D move · S crouch · E interact · Left click: tentacle · R restart act\n" \
			+ "%s · carrying: %s · checkpoint: %s%s" % [
				"LIT" if is_lit else "in the dark", item, State.checkpoint,
				"   ✓ CHECKPOINT" if _flash_time > 0.0 else ""]
	var it := {} if _frozen else _nearest_interact()
	_prompt_label.text = "" if it.is_empty() else "[E] " + str(it["prompt"])


func _update_subtitles(delta: float) -> void:
	_sub_time -= delta
	if _sub_time > 0.0:
		return
	if _subs.is_empty():
		_sub_label.text = ""
		return
	var line: Array = _subs.pop_front()
	_sub_label.text = str(line[1]) if str(line[0]).is_empty() else "%s: %s" % [line[0], line[1]]
	_sub_time = 1.4 + 0.045 * str(line[1]).length()


# ---------------------------------------------------------------- input (prototype only)

static func _setup_input() -> void:
	_add_keys("proto_left", [KEY_A, KEY_LEFT])
	_add_keys("proto_right", [KEY_D, KEY_RIGHT])
	_add_keys("proto_crouch", [KEY_S, KEY_DOWN, KEY_CTRL])
	_add_keys("proto_interact", [KEY_E, KEY_W, KEY_UP])
	_add_keys("proto_restart", [KEY_R])


static func _add_keys(action: StringName, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
