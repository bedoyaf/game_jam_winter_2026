extends OutsideLevel
## Act 3 "dog" level: east of your house, past the old man's garden, into the park.
## Beats and layout: scripts/outside/level_dog/README.md. Built on OutsideLevel and the Street prefab.
##
## In the park the dark is the danger: outside lamplight a dark meter fills (the screen darkens,
## eyes open) and at full the bogeymen eat you. Take the candle at the entrance and light the park
## lamps with the tentacle (ParkLamp: orange ones burn down, yellow ones hold, one is a trap).
## Find Buddy at the far end: he follows you, and from then on every lamp dies fast.
## Good deed: lock Buddy in the old man's garden (gate button) and ring the doorbell: plush dog.

const LINES := "res://content/dialogue/act3.json"  ## all act 3 lines

const HATCH_X := 230.0 * S
const GIRL_X := 530.0 * S
const DOOR_X := 1365.0 * S
const GARDEN_X0 := 1528.0 * S  ## the garden: between the house wall and the gate
const GARDEN_X1 := 1840.0 * S
const KENNEL_X := 1755.0 * S
const PARK_X := 2060.0 * S  ## the dark rule starts here
const CANDLE_X := 2010.0 * S
const DOG_X := 4400.0 * S

const DARK_TIME := 4.0  ## seconds in the dark before you're eaten, on the way there
const DARK_TIME_BACK := 3.2  ## ...and once Buddy follows you
const ORANGE_BURN_BACK := 4.0  ## burn time of the burning-down lamps once Buddy follows
const HOLD_BURN_BACK := Vector2(5.0, 11.0)  ## the lamps that used to hold now last this long (random)
const FOLLOW_GAP := 70.0 * S
const DOG_SPEED := 3300.0
## Spawn (checkpoint) -> park lamp lit when you respawn there, so you never start in the dark.
const SPAWN_LAMPS := {"park": 0, "middle": 3, "dog": 6}

var _dark := 0.0
var _whispered := false
var _dark_overlay: ColorRect
var _eyes: Node2D
var _trap_lit_at := -10.0

@onready var _street: Street = %Street
@onready var _dog: Node2D = %Buddy
@onready var _old_man: Node2D = %OldMan
@onready var _candle: Node2D = %Candle
@onready var _hand_flame: Node2D = %HandFlame
@onready var _trap_eyes: Node2D = %TrapEyes
@onready var _plush: Sprite2D = %Plush  ## the plush dog in the old man's hands at his door
@onready var _held_plush: Sprite2D = %HeldPlush  ## ...and in yours until you deliver it


func _ready() -> void:
	lines_file = LINES
	super()


func _build_level() -> void:
	_dialogue.add_speaker("Buddy", _dog, Vector2(0.0, -450.0))
	_dialogue.add_speaker("Old man", _old_man, Vector2(0.0, -_old_man.body_height * 1.1))
	_dialogue.add_speaker("Girl", _street.girl_window_light, Vector2(0.0, -40.0 * S))
	_build_dark()
	add_interact(HATCH_X, "Give the bogeyman what you carry", _deliver, _carrying_something)
	add_trigger(GIRL_X - 80.0 * S, GIRL_X + 80.0 * S, _dialogue.play.bind("girl_hide_seek"))
	_build_garden()
	_build_park()
	_held_plush.visible = State.flag("has_plushie")
	_dialogue.line_started.connect(func(id: String, i: int, _w: String, _t: String) -> void:
		if id == "old_man_buddy" and i == 3:
			_take_plush())
	for id in ["park", "middle", "dog"]:
		add_checkpoint(id)


# ---------------------------------------------------------------- darkness

func _build_dark() -> void:
	_dark_overlay = ColorRect.new()
	_dark_overlay.color = Color(0, 0, 0, 0)
	_dark_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark_overlay.size = get_viewport().get_visible_rect().size
	_fade.get_parent().add_child(_dark_overlay)
	_fade.get_parent().move_child(_dark_overlay, 0)  # under the HUD labels
	_eyes = Node2D.new()
	_eyes.z_as_relative = false
	_eyes.z_index = 101  # above the lighting, like Unlit
	add_child(_eyes)
	_eyes.draw.connect(_draw_eyes)


func _process(delta: float) -> void:
	super(delta)
	_follow(delta)
	_hand_flame.position = Vector2(170.0 * _player.facing, -330.0 if _player.is_crouching else -560.0)
	_held_plush.position = Vector2(110.0 * _player.facing, -230.0 if _player.is_crouching else -380.0)
	_held_plush.flip_h = _player.facing < 0
	if _frozen:
		return
	var in_park := _player.global_position.x > PARK_X
	var limit := DARK_TIME_BACK if State.flag("dog_found") else DARK_TIME
	if in_park and not is_lit:
		_dark += delta / limit
	else:
		_dark = maxf(0.0, _dark - delta * 2.0 / limit)
	_dark_overlay.color.a = _dark * 0.85
	_eyes.queue_redraw()
	if _dark > 0.5 and not _whispered:
		_whispered = true
		_dialogue.play("whisper")
	elif _dark < 0.2:
		_whispered = false
	if _dark >= 1.0:
		_eaten()


func _eaten() -> void:
	_caught(null)
	_big_label.text = "EATEN"


## Bogeyman eyes opening in the dark around you as the meter fills.
func _draw_eyes() -> void:
	var a := clampf((_dark - 0.25) / 0.5, 0.0, 1.0)
	if a <= 0.0 or _frozen and _dark < 1.0:
		return
	var c := Color(0.95, 0.9, 0.6, a)
	var center := _player.global_position
	var offsets := [Vector2(-1500, -1100), Vector2(1700, -700), Vector2(-2300, -400), Vector2(2400, -1500),
			Vector2(-900, -1900), Vector2(1100, -2100)]
	for i in offsets.size():
		if _dark < 0.3 + i * 0.1:
			break
		var p: Vector2 = center + offsets[i] + Vector2(0.0, sin(Time.get_ticks_msec() / 400.0 + i) * 40.0)
		_eyes.draw_rect(Rect2(p + Vector2(-110, -20), Vector2(70, 40)), c)
		_eyes.draw_rect(Rect2(p + Vector2(40, -20), Vector2(70, 40)), c)


# ---------------------------------------------------------------- park: candle, lamps, Buddy

func _build_park() -> void:
	var lamps := _street.park_lamps
	for lamp in lamps:
		lamp.can_light = State.flag("has_candle")
	lamps[5].toggled.connect(func(_on: bool) -> void: _trap_lit_at = Time.get_ticks_msec() / 1000.0)
	lamps[5].went_out.connect(_on_trap_out)
	var lamp_id: int = SPAWN_LAMPS.get(State.spawn, -1)
	if lamp_id >= 0:
		lamps[lamp_id].light(false)
	_candle.visible = not State.flag("has_candle")
	_hand_flame.visible = State.flag("has_candle")
	add_trigger(PARK_X - 150.0 * S, PARK_X, _dialogue.play.bind("park_entry"))
	add_interact(CANDLE_X, "Take the candle", _take_candle, _not_flag.bind("has_candle"))
	add_trigger(DOG_X - 120.0 * S, DOG_X + 120.0 * S, _find_dog, _not_flag.bind("dog_found"))
	if State.flag("dog_found"):
		_lamps_die_fast()
	if State.flag("gave_dog"):
		_dog.active = false
	elif State.flag("dog_locked"):
		_dog.global_position.x = KENNEL_X
	elif State.flag("dog_found"):
		_dog.global_position.x = _spawns.get_node(State.spawn).global_position.x + FOLLOW_GAP


func _take_candle() -> void:
	State.set_flag("has_candle")
	_candle.visible = false
	_hand_flame.visible = true
	for lamp in _street.park_lamps:
		lamp.can_light = true
	AudioManager.play_sfx("objects/book_take")
	_dialogue.play("hint_light")


func _on_trap_out() -> void:
	if Time.get_ticks_msec() / 1000.0 - _trap_lit_at < 1.5:
		_dialogue.play("lamp_trap")
		var tw := create_tween()
		tw.tween_property(_trap_eyes, "scale", Vector2(1.8, 1.8), 0.12)
		tw.tween_property(_trap_eyes, "scale", Vector2.ONE, 0.5)


func _find_dog() -> void:
	State.set_flag("dog_found")
	AudioManager.play_sfx("objects/creak_03", -6.0)
	_dialogue.play("buddy_found")
	_lamps_die_fast()


## Once Buddy follows you, every lamp dies fast, even the ones that held.
func _lamps_die_fast() -> void:
	for lamp in _street.park_lamps:
		var holds := lamp.burn_time <= 0.0
		lamp.shorten(randf_range(HOLD_BURN_BACK.x, HOLD_BURN_BACK.y) if holds else ORANGE_BURN_BACK)


func _dog_following() -> bool:
	return State.flag("dog_found") and not State.flag("dog_locked") and not State.flag("gave_dog")


## Buddy trails you: he runs to within FOLLOW_GAP of you and waits there.
func _follow(delta: float) -> void:
	if not _dog_following():
		return
	var dx := _player.global_position.x - _dog.global_position.x
	if absf(dx) <= FOLLOW_GAP:
		return
	var step := signf(dx) * minf(absf(dx) - FOLLOW_GAP, DOG_SPEED * delta)
	_dog.global_position.x += step
	_dog.facing = 1 if dx > 0.0 else -1


# ---------------------------------------------------------------- the old man's garden (good deed)

func _build_garden() -> void:
	_street.gate_button.activated.connect(_on_gate_button)
	_street.garden_gate.visible = State.flag("gate_closed")
	_old_man.active = false
	add_interact(DOOR_X, "Ring the doorbell", _ring, _not_flag.bind("gave_dog"))


## The button on the house wall opens and closes the gate. Closed with Buddy inside: he's home.
func _on_gate_button() -> void:
	var closing := not State.flag("gate_closed")
	State.set_flag("gate_closed", closing)
	_street.garden_gate.visible = closing
	AudioManager.play_sfx("objects/creak_02", -4.0)
	if closing and _dog_following() and _in_garden(_dog.global_position.x):
		State.set_flag("dog_locked")
		_dog.run([{"walk": KENNEL_X}, {"face": 1}])
		_dialogue.play("gate_buddy_home")
	elif not closing and State.flag("dog_locked") and not State.flag("gave_dog"):
		State.set_flag("dog_locked", false)  # he follows you again
		_dialogue.play("gate_open")
	else:
		_dialogue.play("gate_closed" if closing else "gate_open")


func _in_garden(x: float) -> bool:
	return x >= GARDEN_X0 and x <= GARDEN_X1


func _ring() -> void:
	AudioManager.play_sfx("objects/lamp_switch_01")  # TODO: a real doorbell sound
	if _old_man.active:
		return
	_old_man.global_position.x = DOOR_X
	_old_man.facing = 1 if _player.global_position.x >= DOOR_X else -1  # he looks at the boy
	if State.flag("dog_locked"):
		State.set_flag("gave_dog")
		State.set_flag("has_plushie")
		_dialogue.play("old_man_buddy")
		_old_man.run([{"show": DOOR_X}, {"wait": 14.0}, {"call": _take_plush}, {"hide": true}])
		_plush.global_position = Vector2(DOOR_X + 230.0 * _old_man.facing, -560.0)
		_plush.flip_h = _old_man.facing < 0
		_plush.visible = true
		_dog.run([{"wait": 5.0}, {"walk": DOOR_X + 40.0 * S}, {"face": -1}, {"wait": 9.0}, {"hide": true}])
	else:
		_dialogue.play("old_man_nobody")
		_old_man.run([{"show": DOOR_X}, {"wait": 5.0}, {"hide": true}])


# ---------------------------------------------------------------- end

## The old man hands the plush over (on his "(You got a plush dog.)" line, or as he goes in).
func _take_plush() -> void:
	_plush.visible = false
	_held_plush.visible = State.flag("has_plushie")


func _deliver() -> void:
	var fake := State.flag("has_plushie")
	_held_plush.visible = false
	var text := "You give the bogeyman the %s.\n\"…A FRIEND. GOOD.\"\n\n" % ("PLUSH DOG" if fake else "DOG")
	if fake:
		text += "It couldn't tell the difference.\nGood deed done (fakes: 1 / 1)."
	else:
		text += "The old man still whistles for Buddy.\n(fakes: 0 / 1)"
	_end(text)


func _carrying_something() -> bool:
	return State.flag("has_plushie") or _dog_following()


# ---------------------------------------------------------------- OutsideLevel overrides

func _carried_item() -> String:
	var items: Array[String] = []
	if State.flag("has_candle"):
		items.append("candle")
	if _dog_following():
		items.append("Buddy (following)")
	if State.flag("has_plushie"):
		items.append("plush dog")
	return "nothing" if items.is_empty() else ", ".join(items)


func _caught_line(npc: Node2D) -> String:
	return "eaten" if npc == null else super(npc)
