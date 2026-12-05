extends Node2D
## Act 1 "book" level: the street and the old man's house, from Jakub's prototype
## (doc/act1_impl_jakub.md), rebuilt with the real player, LightSource/Lamp lights and the tentacle.
##
## CAUGHT = the player is lit AND an NPC sees them. Lit = inside an enabled light's range, inside
## its room (metadata "room"), and not crouched in cover (unless the light has "ignores_cover").
## Positions are prototype px × S (S = player sprite height / prototype player height).
## The house interior sits at x + HOUSE, to the right of the street; doors teleport between them.

const State := preload("res://scripts/outside/level_book/level_book_state.gd")

const S := 990.0 / 56.0
const HOUSE := 3000.0 * S
const NO_ROOM := Vector2(-1e7, 1e7)

const STAND_POINT := -48.0 * S   ## point tested for light, from the floor
const CROUCH_POINT := -24.0 * S
const INTERACT_RANGE := 45.0 * S
const TENTACLE_Y := -40.0 * S
const TENTACLE_CROUCH_Y := -24.0 * S
const FLICKERS_NEEDED := 3

# street
const HATCH_X := 230.0 * S
const GIRL_WINDOW_X := 530.0 * S
const OLD_MAN_WINDOW_X := 1180.0 * S
const DOOR_X := 1365.0 * S
# house
const FRONT_DOOR_X := HOUSE + 40.0 * S
const RADIO_X := HOUSE + 600.0 * S
const CHAIR_X := HOUSE + 860.0 * S
const FLOOR_LAMP_X := HOUSE + 900.0 * S
const SHELF_X := HOUSE + 1015.0 * S
const STUDY_ENTRY_X := HOUSE + 975.0 * S
const WINDOW_X := HOUSE + 1280.0 * S

var is_lit := false

var _triggers: Array = []   # {x0, x1, action, condition, fired}
var _interacts: Array = []  # {x, prompt, action, enabled}
var _covers: Array[Control] = []
var _frozen := false
var _ended := false
var _flickers := 0
var _radio_busy := false
var _crouch_hint_done := false
var _tentacle_hint_done := false
var _subs: Array = []  # [who, text]
var _sub_time := 0.0
var _flash_time := 0.0
var _hud: Label
var _sub_label: Label
var _prompt_label: Label
var _big_label: Label
var _fade: ColorRect

@onready var _player: CharacterBody2D = %Player
@onready var _camera: Camera2D = %Player.get_node("Camera2D")
@onready var _tentacle: Node2D = %Tentacle
@onready var _snow: Snow = %Snow
@onready var _debug: Node2D = %Debug
@onready var _spawns: Node2D = %Spawns
@onready var _bedside: Lamp = %Bedside
@onready var _girl_window_light: LightSource = %GirlWindowLight
@onready var _porch: Lamp = %Porch
@onready var _window_man: Node2D = %WindowMan
@onready var _floor_lamp: Lamp = %FloorLamp
@onready var _desk_lamp: Lamp = %DeskLamp
@onready var _radio_target: TentacleTarget = %RadioTarget
@onready var _doctor: Node2D = %Doctor
@onready var _study_man: Node2D = %StudyMan
@onready var _book: CanvasItem = %Book


func _ready() -> void:
	_covers = [%Hedge, %Desk]
	_build_ui()
	_debug.draw.connect(_draw_debug)
	for npc in [_window_man, _doctor, _study_man]:
		npc.said.connect(say)
	_build_street()
	_build_house()
	_spawn_at(State.spawn if _spawns.has_node(State.spawn) else "start")
	_after_spawn()


# ---------------------------------------------------------------- street (beats 1–3, 7–9)

func _build_street() -> void:
	add_interact(HATCH_X, "Give the bogeyman what you carry", _deliver, _carrying_something)

	# Girl's house. Way there: her bedside lamp is on. Way back: dark until the signal.
	_bedside.set_on(not State.flag("book_taken") or State.flag("girl_window_open"))
	_bedside.toggled.connect(_on_bedside_toggled)
	_girl_window_light.enabled = State.flag("girl_window_open")
	add_trigger(450.0 * S, 620.0 * S, _girl_way_there, _not_flag.bind("book_taken"))
	add_trigger(380.0 * S, 700.0 * S, _girl_awake_hint, _girl_waiting_for_signal)
	add_trigger(430.0 * S, 640.0 * S, _girl_way_back, _girl_can_talk)
	add_interact(GIRL_WINDOW_X, "Give the book to the girl", _give_book, _girl_can_take_book)

	# Old man's house.
	_porch.toggled.connect(_on_porch_toggled)
	add_interact(DOOR_X, "Sneak inside", _teleport.bind("front"), _not_flag.bind("book_taken"))
	_window_man.active = false
	if not State.flag("book_taken"):
		_window_man.run([
			{"wait": 2.0},
			{"show": OLD_MAN_WINDOW_X},
			{"say": "Buddy? …Is that you, boy?"},
			{"wait": 2.5},
			{"hide": true},
			{"wait": 5.0},
			{"show": OLD_MAN_WINDOW_X},
			{"say": "(whistles) You always came back when I whistled…"},
			{"wait": 2.5},
			{"hide": true},
			{"wait": 3.0},
		], true)


func _after_spawn() -> void:
	if State.checkpoint == "start" and not State.flag("intro_done"):
		State.set_flag("intro_done")
		State.save_checkpoint(State.checkpoint)
		say("Bogeyman", "EVERYTHING WILL BE OK… IF YOU BRING ME A BOOK OF FAIRY TALES.")


func _girl_way_there() -> void:
	say("Mother", "No story tonight, sweetie. Your book got soaked in the rain.")
	say("Girl", "But I can't sleep without a story…")
	say("Mother", "Just close your eyes. There's nothing out there.")
	say("Girl", "There is. A shadow. Under my window.")


func _girl_awake_hint() -> void:
	say("Girl", "(whispering, inside) …can't sleep… can't sleep…")


## The good-deed signal: flicker her bedside lamp until she comes to the window.
func _on_bedside_toggled(_on: bool) -> void:
	if not _girl_waiting_for_signal():
		return
	_flickers += 1
	if _flickers == 1:
		say("Girl", "(inside) …Mom?")
	elif _flickers == 2:
		say("Girl", "(inside) …Is someone there?")
	elif _flickers >= FLICKERS_NEEDED:
		State.set_flag("girl_window_open")
		_girl_window_light.enabled = true
		say("", "(She opens the window and leans out. Her light falls on the street.)")
		say("Girl", "Is it you? The shadow? …I'm not scared of you.")


func _girl_way_back() -> void:
	say("Girl", "Hey! …Are you the shadow?")
	say("Girl", "No… you're just a kid.")
	if State.flag("has_book"):
		say("Girl", "Is that… a storybook? Can I have it? Please? I can't sleep.")


func _give_book() -> void:
	State.set_flag("has_book", false)
	State.set_flag("has_comic")
	State.set_flag("gave_book")
	say("Girl", "Thank you! You can have this, it's boring anyway.")
	say("", "(You got the girl's comic.)")


func _on_porch_toggled(on: bool) -> void:
	if not on and _window_man.active:
		say("Old man", "Bulb's gone again…")


## End of act 1 (the real game hands this to Martin's basement).
func _deliver() -> void:
	var fake := State.flag("has_comic")
	var text := "You give the bogeyman the %s.\n\"…FAIRY TALES. GOOD.\"\n\n" % ("COMIC" if fake else "BOOK")
	if fake:
		text += "It couldn't tell the difference.\nGood deed done (fakes: 1 / 1)."
	else:
		text += "The girl still can't sleep.\n(fakes: 0 / 1)"
	_freeze()
	_ended = true
	_big_label.text = text + "\n\nPress interact to play again"


# ---------------------------------------------------------------- house (beats 4–6)

func _build_house() -> void:
	add_interact(FRONT_DOOR_X, "Leave by the front door", _teleport.bind("porch"))
	add_trigger(HOUSE + 150.0 * S, HOUSE + 260.0 * S, _overhear, _not_flag.bind("heard_talk"))
	add_checkpoint("living_room")
	_radio_target.activated.connect(_on_radio)
	_floor_lamp.toggled.connect(_on_floor_lamp)
	add_checkpoint("study")
	_book.visible = not State.flag("book_taken")
	add_interact(SHELF_X, "Take the fairy-tale book", _take_book, _not_flag.bind("book_taken"))
	add_interact(WINDOW_X, "Climb out of the window", _teleport.bind("side_yard"), _has_flag.bind("window_open"))
	_study_man.active = false


func _overhear() -> void:
	State.set_flag("heard_talk")
	say("Old man", "(from the kitchen) Twelve years he slept at my feet. Then one night he just… ran.")
	say("Doctor", "He'll come back, Walter. Dogs do.")
	say("Doctor", "Meanwhile I'm teaching anatomy with a plastic skeleton missing half its ribs.")
	say("Doctor", "The students call him Mr. Bones. They laugh more than they learn.")
	say("Old man", "(from the kitchen) So get them a real one.")
	say("Doctor", "Ha! From where, the graveyard?")


func _on_radio() -> void:
	if _radio_busy or not _doctor.active or not _doctor.is_idle():
		return
	_radio_busy = true
	say("Radio", "KSSHHH… and now, the evening news…")
	_doctor.run([
		{"wait": 0.8},
		{"say": "Walter, your radio's acting up again!"},
		{"walk": RADIO_X},
		{"hide": true},
		{"wait": 5.0},
		{"call": _radio_off},
		{"show": RADIO_X},
		{"walk": CHAIR_X},
		{"face": -1},
	])


func _radio_off() -> void:
	_radio_busy = false
	say("Doctor", "There. Peace and quiet.")


## The trap: snuffing the floor lamp doesn't help, he just turns it back on.
func _on_floor_lamp(on: bool) -> void:
	if on or not _doctor.active or not _doctor.is_idle():
		return
	_doctor.run([
		{"say": "These old fuses…"},
		{"wait": 1.0},
		{"walk": FLOOR_LAMP_X},
		{"face": 1},
		{"wait": 1.0},
		{"call": _floor_lamp.set_on.bind(true)},
		{"walk": CHAIR_X},
		{"face": -1},
	])


func _take_book() -> void:
	State.set_flag("book_taken")
	State.set_flag("has_book")
	_book.visible = false
	say("Old man", "(from the kitchen) Doctor? Did you take something from the study?")
	_study_man.run([
		{"wait": 3.0},
		{"show": STUDY_ENTRY_X},
		{"face": 1},
		{"walk": SHELF_X},
		{"wait": 1.0},
		{"say": "Martha's book… gone?"},
		{"wait": 2.0},
		{"say": "…No. I must have moved it. I'm getting old."},
		{"wait": 1.5},
		{"walk": WINDOW_X - 10.0 * S},
		{"say": "Stuffy in here…"},
		{"wait": 1.0},
		{"call": _open_window},
		{"walk": STUDY_ENTRY_X},
		{"hide": true},
	])


func _open_window() -> void:
	State.set_flag("window_open")
	say("", "(He opened the window.)")


# ---------------------------------------------------------------- conditions

func _not_flag(flag_name: String) -> bool:
	return not State.flag(flag_name)


func _has_flag(flag_name: String) -> bool:
	return State.flag(flag_name)


func _carrying_something() -> bool:
	return State.flag("has_book") or State.flag("has_comic")


func _girl_waiting_for_signal() -> bool:
	return State.flag("book_taken") and not State.flag("girl_window_open")


func _girl_can_talk() -> bool:
	return State.flag("girl_window_open") and not State.flag("gave_book")


func _girl_can_take_book() -> bool:
	return State.flag("girl_window_open") and State.flag("has_book") and not State.flag("gave_book")


# ---------------------------------------------------------------- helpers

## Runs `action` once when the player walks into [x0, x1] (and `condition` is true, if given).
func add_trigger(x0: float, x1: float, action: Callable, condition := Callable()) -> void:
	_triggers.append({"x0": x0, "x1": x1, "action": action, "condition": condition, "fired": false})


func add_interact(x: float, prompt: String, action: Callable, enabled := Callable()) -> void:
	_interacts.append({"x": x, "prompt": prompt, "action": action, "enabled": enabled})


## Saves when the player walks past the spawn marker of that name.
func add_checkpoint(id: String) -> void:
	var x: float = (_spawns.get_node(id) as Node2D).global_position.x
	add_trigger(x - 15.0 * S, x + 15.0 * S, _reach_checkpoint.bind(id))


func say(who: String, text: String) -> void:
	_subs.append([who, text])


func _spawn_at(id: String) -> void:
	State.save_checkpoint(id)
	_player.global_position = (_spawns.get_node(id) as Node2D).global_position
	_player.velocity = Vector2.ZERO
	_snow.enabled = _player.global_position.x < HOUSE - 500.0 * S  # no snow indoors
	_camera.reset_smoothing()


## Walk through a door: fade, move to the spawn there (it becomes the checkpoint), fade in.
func _teleport(id: String) -> void:
	_freeze()
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.25)
	tw.tween_callback(_spawn_at.bind(id))
	tw.tween_property(_fade, "color:a", 0.0, 0.25)
	tw.tween_callback(_unfreeze)


func _freeze() -> void:
	_frozen = true
	_player.velocity = Vector2.ZERO
	_player.set_physics_process(false)


func _unfreeze() -> void:
	_frozen = false
	_player.set_physics_process(true)


func _reach_checkpoint(id: String) -> void:
	if State.checkpoint == id:
		return
	State.save_checkpoint(id)
	_flash_time = 1.5


# ---------------------------------------------------------------- light & detection

func player_point() -> Vector2:
	return Vector2(_player.global_position.x, CROUCH_POINT if _player.is_crouching else STAND_POINT)


func in_cover(p: Vector2) -> bool:
	for c in _covers:
		if c.get_global_rect().has_point(p):
			return true
	return false


func is_point_lit(p: Vector2) -> bool:
	for node in get_tree().get_nodes_in_group("light"):
		var l := node as LightSource
		if l == null or not l.enabled or not l.is_visible_in_tree():
			continue
		var room: Vector2 = l.get_meta("room", NO_ROOM)
		if p.x < room.x or p.x > room.y:
			continue
		var to_p := p - l.global_position
		if to_p.length() > l.light_range:
			continue
		if l.type == LightSource.Type.SPOT:
			var aim := Vector2.DOWN.rotated(l.global_rotation)
			if to_p.normalized().dot(aim) < cos(deg_to_rad(l.outer_angle)):
				continue
		if not l.get_meta("ignores_cover", false) and in_cover(p):
			continue
		return true
	return false


func npc_sees(npc: Node2D, p: Vector2) -> bool:
	if not npc.active or npc.view_range <= 0.0:
		return false
	if p.x < npc.room.x or p.x > npc.room.y:
		return false
	var dx: float = p.x - npc.global_position.x
	if absf(dx) > npc.view_range:
		return false
	if npc.facing != 0 and absf(dx) > 12.0 * S and signf(dx) != float(npc.facing):
		return false
	return true


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	_update_subtitles(delta)
	_flash_time -= delta
	_tentacle.enabled = not _frozen
	if not _frozen:
		_tentacle.position.y = TENTACLE_CROUCH_Y if _player.is_crouching else TENTACLE_Y
		_check_triggers()
		_check_hints()
		var p := player_point()
		is_lit = is_point_lit(p)
		if is_lit:
			for npc in [_window_man, _doctor, _study_man]:
				if npc_sees(npc, p):
					_caught(npc)
					break
	_update_hud()
	_debug.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if _ended:
		State.reset()
		SceneManager.reload_scene()
	elif not _frozen:
		var it := _nearest_interact()
		if not it.is_empty():
			(it["action"] as Callable).call()


func _check_triggers() -> void:
	var x := _player.global_position.x
	for t in _triggers:
		if t["fired"] or x < t["x0"] or x > t["x1"]:
			continue
		var condition: Callable = t["condition"]
		if condition.is_valid() and not condition.call():
			continue
		t["fired"] = true
		(t["action"] as Callable).call()


## Hints from doc/act1_jakub.md: crouch when the old man first shows up, tentacle near the porch lamp.
func _check_hints() -> void:
	if not _crouch_hint_done and _window_man.active:
		_crouch_hint_done = true
		say("", "(Hold S to crouch. Crouching inside the hedge hides you.)")
	if not _tentacle_hint_done and _porch.enabled \
			and _tentacle.global_position.distance_to(_porch.global_position) <= _tentacle.reach:
		_tentacle_hint_done = true
		say("", "(Left click the porch lamp to switch it off with your tentacle.)")


func _nearest_interact() -> Dictionary:
	var best := {}
	var best_dist := INTERACT_RANGE
	for it in _interacts:
		var enabled: Callable = it["enabled"]
		if enabled.is_valid() and not enabled.call():
			continue
		var dist := absf(float(it["x"]) - _player.global_position.x)
		if dist <= best_dist:
			best = it
			best_dist = dist
	return best


func _caught(npc: Node2D) -> void:
	_freeze()
	_subs.clear()
	_sub_time = 0.0
	say(npc.npc_name, "Who's there?!")
	_big_label.text = "CAUGHT"
	await get_tree().create_timer(1.4).timeout
	State.restore_checkpoint()
	SceneManager.reload_scene()


# ---------------------------------------------------------------- debug drawing (above the lighting)

func _draw_debug() -> void:
	for npc in [_window_man, _doctor, _study_man]:
		if not npc.active or npc.view_range <= 0.0:
			continue
		var eye: Vector2 = npc.global_position + Vector2(0.0, -npc.body_height * 0.9)
		for side in [-1, 1]:
			if npc.facing == 0 or npc.facing == side:
				_debug.draw_line(eye, eye + Vector2(side * npc.view_range, 0.0), Color(1, 0.2, 0.15, 0.4), -1.0)
	var h: float = _player.crouch_height if _player.is_crouching else _player.stand_height
	var body := Rect2(_player.global_position.x - 150.0, -h, 300.0, h)
	if is_lit:
		_debug.draw_rect(body.grow(40.0), Color(1.0, 0.8, 0.2, 0.8), false, -1.0)
	elif in_cover(player_point()):
		_debug.draw_rect(body.grow(40.0), Color(1, 1, 1, 0.5), false, -1.0)


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var vs := get_viewport().get_visible_rect().size
	_hud = _make_label(ui, 18)
	_hud.position = Vector2(16.0, 10.0)
	_sub_label = _make_label(ui, 26)
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_label.position = Vector2(vs.x * 0.1, vs.y - 150.0)
	_sub_label.size = Vector2(vs.x * 0.8, 60.0)
	_prompt_label = _make_label(ui, 22)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.position = Vector2(0.0, vs.y - 70.0)
	_prompt_label.size = Vector2(vs.x, 40.0)
	_big_label = _make_label(ui, 36)
	_big_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big_label.position = Vector2(0.0, vs.y * 0.2)
	_big_label.size = Vector2(vs.x, vs.y * 0.4)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.size = vs
	ui.add_child(_fade)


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
	_hud.text = "A/D move · S crouch · E interact · Left click: tentacle\n" \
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
