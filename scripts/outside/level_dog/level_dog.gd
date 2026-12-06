extends OutsideLevel
## Act 3 "dog" level: east of your house, past the old man's garden, into the park.
## Beats and layout: scripts/outside/level_dog/README.md. Built on OutsideLevel and the Street prefab.
##
## In the park the dark is the danger: outside lamplight a dark meter fills (the screen darkens,
## eyes open) and at full the bogeymen eat you. Take the candle at the entrance and light the park
## lamps with the tentacle (ParkLamp: orange ones burn down, yellow ones hold, one is a trap).
## Find Fido at the far end: he follows you, and from then on every lamp dies fast.
## Good deed: lock Fido in the old man's garden (gate button): he comes out with the plush dog.

const LINES := "res://content/dialogue/act3.json"  ## all act 3 lines

const HATCH_X := 230.0 * S
const GIRL_X := 530.0 * S
const DOOR_X := 1365.0 * S
const GARDEN_X0 := 1458.0 * S  ## the garden: between the house wall and the gate (_garden_x1())
const PARK_X := 2060.0 * S  ## the dark rule starts here
const CANDLE_X := 2010.0 * S
const DOG_X := 4400.0 * S

const DARK_TIME := 9.0  ## seconds in the dark before you're eaten, on the way there
const DARK_TIME_BACK := 12.0  ## ...and once Fido follows you (easier: the way back is long)
const FOREST_SPEED := 0.6  ## walking speed in the park, times the normal speed
const DARK_SHAKE := 90.0  ## screen shake at a full dark meter (world units); grows with the meter
const HAUNT_SHAKE := 10.0  ## constant tiny tremble on the way out of the park with Fido
const HAUNT_EYES := 4  ## eyes always watching on the way out of the park with Fido
const EYES_TEX := preload("res://content/sprites/outside/other/evil_eyes.png")
const EYES_SHADER := preload("res://content/shaders/outside_sky_only.gdshader")
const EYES_ALPHA := 0.6  ## the forest eyes are faint: far away in the dark
const EYES_SIZE := Vector2(190, 88)
const EYES_REGION := Rect2(731, 449, 987, 457)  ## the drawn pair of eyes in that image
const GATE_CLOSED_W := 120.0  ## the closed gate is a thin bar at its park end; open, it swings wide
const GATE_SWING := 0.5  ## seconds to swing open or shut
## The way back: after finding Fido the park lamps go out one by one, far end first (toward town).
const SHUTOFF_DELAY := 8.0  ## seconds after finding Fido before the first lamp goes
const SHUTOFF_INTERVAL := 9.0  ## seconds between lamps going out
const SHAKE_STRENGTH := 80.0  ## screen shake when Fido is found (world units)
const SHAKE_TIME := 0.8
const FOLLOW_GAP := 70.0 * S
## From the held candle's flame (HandFlame's origin) to the bottom of its holder, where the
## tentacle grips it (candle.png at the HandFlame/Art scale 0.2).  # martin
const CANDLE_GRIP := Vector2(2.0, 185.0)
const DOG_SPEED := 3300.0
## Spawn (checkpoint) -> park lamp lit when you respawn there, so you never start in the dark.
const SPAWN_LAMPS := {"park": 0, "middle": 3, "dog": 6}

var _dark := 0.0
var _whispered := false
var _dark_overlay: ColorRect
## The dark meter's heartbeat: louder and faster as it fills. Its own player (on the SFX bus),
## because AudioManager's one-shots can't follow the meter's volume and speed every frame.
var _heart: AudioStreamPlayer
var _eyes: Node2D
var _trap_lit_at := -10.0
var _kick := 0.0  # one-off shake left (world units), see _shake()
var _kick_decay := 1.0
var _cam_base := Vector2.ZERO
var _speeds := Vector2.ZERO  # the player's normal walk / crouch speed
var _gate_block: CollisionShape2D  # makes the closed garden gate solid
var _gate_open_x := 0.0  # left edge of the open gate
var _gate_hinge_x := 0.0  # its right (park) edge, where the closed bar stays
var _gate_tween: Tween

@onready var _street: Street = %Street
@onready var _dog: Node2D = %Fido
@onready var _old_man: Node2D = %OldMan
@onready var _candle: Node2D = %Candle
@onready var _hand_flame: Node2D = %HandFlame
@onready var _trap_eyes: Node2D = %TrapEyes
@onready var _trap_target: TentacleTarget = %TrapEyesTarget  ## burn the eyes: the trap lamp holds
@onready var _torch: ParkLamp = %Torch  ## unlit practice torch by the sign, still in the safe town
@onready var _plush: Sprite2D = %Plush  ## the plush dog in the old man's hands at his door
@onready var _held_plush: Sprite2D = %HeldPlush  ## ...and in yours until you deliver it


func _ready() -> void:
	lines_file = LINES
	super()


func _build_level() -> void:
	_dialogue.add_speaker("Fido", _dog, Vector2(0.0, -_dog.body_height * 1.1))
	_dialogue.add_speaker("Old man", _old_man, Vector2(0.0, -_old_man.body_height * 1.1))
	_dialogue.add_speaker("Girl", _street.girl_window_light, Vector2(0.0, -40.0 * S))
	_cam_base = _camera.offset
	_speeds = Vector2(_player.walk_speed, _player.crouch_speed)
	_build_dark()
	add_interact(HATCH_X, "Give the bogeyman what you carry", _deliver, _carrying_something)
	add_trigger(GIRL_X - 80.0 * S, GIRL_X + 80.0 * S, _dialogue.play.bind("girl_hide_seek"))
	_build_garden()
	_build_park()
	_held_plush.visible = State.flag("has_plushie")
	_dialogue.line_started.connect(func(id: String, i: int, _w: String, _t: String) -> void:
		if id == "old_man_fido" and i == 3:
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
	_eyes.z_index = 101  # above the lighting, like Unlit, but only over the sky: far behind everything
	var sky_only := ShaderMaterial.new()
	sky_only.shader = EYES_SHADER
	_eyes.material = sky_only
	add_child(_eyes)
	_eyes.draw.connect(_draw_eyes)
	_heart = AudioStreamPlayer.new()
	_heart.stream = load("res://content/sfx/shoggoth/heart_beat.ogg")
	_heart.bus = &"SFX"
	add_child(_heart)
	_heart.finished.connect(func() -> void:
		if _dark > 0.01 and not _frozen:
			_heart.play())  # keep beating even if the file isn't set to loop


func _update_heart() -> void:
	if _dark <= 0.01 or _frozen and _dark < 1.0:
		if _heart.playing:
			_heart.stop()
		return
	if not _heart.playing:
		_heart.play()
	_heart.volume_db = linear_to_db(clampf(_dark * 1.6, 0.0, 1.0))  # full volume from ~60 %
	_heart.pitch_scale = 1.0 + 0.5 * _dark  # and faster


func _process(delta: float) -> void:
	super(delta)
	_follow(delta)
	if State.flag("has_candle") and _tentacle.is_busy():
		_hand_flame.global_position = _tentacle.tip_position() - CANDLE_GRIP  # the tentacle carries it to the lamp, by the holder  # martin
	else:
		_hand_flame.position = Vector2(170.0 * _player.facing, -330.0 if _player.is_crouching else -560.0) * _player.size  # martin: size
	_held_plush.position = Vector2(110.0 * _player.facing, -230.0 if _player.is_crouching else -380.0) * _player.size  # martin: size
	_held_plush.flip_h = _player.facing < 0
	_update_shake(delta)
	_update_heart()
	if _frozen:
		return
	var in_park := _player.global_position.x > PARK_X
	if not in_park and State.flag("dog_found") and State.flag("has_candle"):
		_leave_candle()
	var k := FOREST_SPEED if in_park else 1.0  # wading through the forest
	_player.walk_speed = _speeds.x * k
	_player.crouch_speed = _speeds.y * k
	var limit := DARK_TIME_BACK if State.flag("dog_found") else DARK_TIME
	if in_park and not is_lit:
		_dark += delta / limit
	else:
		_dark = maxf(0.0, _dark - delta * 2.0 / limit)
	# Darkness closes in with a reddish heartbeat that speeds up as the meter fills.
	var beat := pow(maxf(0.0, sin(Time.get_ticks_msec() / 1000.0 * (4.0 + 6.0 * _dark))), 8.0)
	_dark_overlay.color = Color(0.25 * beat * _dark, 0.0, 0.0, _dark * 0.85)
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
## On the way back (Fido found) there are twice as many and they open sooner.
func _draw_eyes() -> void:
	var back := State.flag("dog_found")
	var haunted := _haunted()  # some eyes always watch you on the way out, even in the light
	var start := 0.12 if back else 0.25
	var a := clampf((_dark - start) / 0.5, 0.0, 1.0)
	if haunted:
		a = maxf(a, 0.45)
	if a <= 0.0 or _frozen and _dark < 1.0:
		return
	var c := Color(1, 1, 1, a * EYES_ALPHA)
	var center := _player.global_position
	var offsets := [Vector2(-1500, -1100), Vector2(1700, -700), Vector2(-2300, -400), Vector2(2400, -1500),
			Vector2(-900, -1900), Vector2(1100, -2100)]
	if back:
		offsets.append_array([Vector2(-3000, -1300), Vector2(3100, -900), Vector2(-400, -2500),
				Vector2(600, -1500), Vector2(-2000, -2200), Vector2(2000, -2400)])
	var step := 0.6 / offsets.size()
	for i in offsets.size():
		if _dark < start + 0.05 + i * step and not (haunted and i < HAUNT_EYES):
			break
		var p: Vector2 = center + offsets[i] + Vector2(0.0, sin(Time.get_ticks_msec() / 400.0 + i) * 40.0)
		_eyes.draw_texture_rect_region(EYES_TEX, Rect2(p - EYES_SIZE * 0.5, EYES_SIZE), EYES_REGION, c)


# ---------------------------------------------------------------- park: candle, lamps, Fido

func _build_park() -> void:
	var lamps := _street.park_lamps
	for lamp in lamps:
		lamp.can_light = State.flag("has_candle")
	_torch.can_light = State.flag("has_candle")
	lamps[5].toggled.connect(func(_on: bool) -> void: _trap_lit_at = Time.get_ticks_msec() / 1000.0)
	lamps[5].went_out.connect(_on_trap_out)
	_trap_target.activated.connect(_burn_trap_eyes)
	if State.flag("trap_eyes_burnt"):
		_trap_eyes.visible = false
		lamps[5].burn_time = 0.0
	_trap_target.enabled = State.flag("has_candle") and not State.flag("trap_eyes_burnt")
	var lamp_id: int = SPAWN_LAMPS.get(State.spawn, -1)
	if lamp_id >= 0:
		lamps[lamp_id].light(false)
	_candle.visible = not State.flag("has_candle")
	_hand_flame.visible = State.flag("has_candle")
	add_trigger(PARK_X - 150.0 * S, PARK_X, _dialogue.play.bind("park_entry"))
	add_interact(CANDLE_X, "Take the candle", _take_candle, _not_flag.bind("has_candle"))
	add_trigger(DOG_X - 120.0 * S, DOG_X + 120.0 * S, _find_dog, _not_flag.bind("dog_found"))
	if State.flag("dog_found"):
		_start_shutoff()
	if State.flag("gave_dog"):
		_dog.active = false
	elif State.flag("dog_locked"):
		_dog.global_position.x = _kennel_x()
	elif State.flag("dog_found"):
		_dog.global_position.x = _spawns.get_node(State.spawn).global_position.x + FOLLOW_GAP


func _take_candle() -> void:
	State.set_flag("has_candle")
	_candle.visible = false
	_hand_flame.visible = true
	for lamp in _street.park_lamps:
		lamp.can_light = true
	_torch.can_light = true
	_trap_target.enabled = not State.flag("trap_eyes_burnt")
	AudioManager.play_sfx("objects/book_take")
	_dialogue.play("hint_light")


func _on_trap_out() -> void:
	if Time.get_ticks_msec() / 1000.0 - _trap_lit_at < 1.5:
		_dialogue.play("lamp_trap")
		var tw := create_tween()
		tw.tween_property(_trap_eyes, "scale", Vector2(1.8, 1.8), 0.12)
		tw.tween_property(_trap_eyes, "scale", Vector2.ONE, 0.5)


## The eyes under the trap lamp blow it out. Burn them with the candle (tentacle) and that lamp
## holds like a steady one.
func _burn_trap_eyes() -> void:
	State.set_flag("trap_eyes_burnt")
	_trap_target.enabled = false
	_street.park_lamps[5].burn_time = 0.0
	AudioManager.play_sfx("objects/creak_03", -4.0)
	_dialogue.play("trap_eyes_burnt")
	var tw := create_tween()
	tw.tween_property(_trap_eyes, "scale", Vector2(1.5, 0.2), 0.25)
	tw.tween_property(_trap_eyes, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void: _trap_eyes.visible = false)


## On the way out with Fido the candle stays at the park entrance where you found it.
func _leave_candle() -> void:
	State.set_flag("has_candle", false)
	_hand_flame.visible = false
	_candle.visible = true
	_trap_target.enabled = false
	AudioManager.play_sfx("objects/book_take")
	_dialogue.play("candle_left")


func _find_dog() -> void:
	State.set_flag("dog_found")
	AudioManager.play_sfx("dog/dog_bark%d" % randi_range(1, 5))  # one of the 5 barks, with the "Woof!"
	_dialogue.play("fido_found")
	_shake(SHAKE_STRENGTH, SHAKE_TIME)
	_rumble()
	_start_shutoff()


## The way back: slowly, far end first, every park lamp goes out for good (can't be relit).
func _start_shutoff() -> void:
	var lamps: Array = _street.park_lamps.duplicate()
	lamps.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x > b.global_position.x)
	await get_tree().create_timer(SHUTOFF_DELAY).timeout
	for lamp in lamps:
		if not is_inside_tree():
			return
		lamp.can_light = false
		lamp.die()
		await get_tree().create_timer(SHUTOFF_INTERVAL).timeout


## A one-off screen shake of `strength` that settles over `time` seconds.
func _shake(strength: float, time: float) -> void:
	_kick = strength
	_kick_decay = strength / time


## On the way out of the park with Fido (until you leave it): eyes always watch, the screen trembles.
func _haunted() -> bool:
	return State.flag("dog_found") and not State.flag("gave_dog") and _player.global_position.x > PARK_X


## Camera shake: the one-off kick plus a tremble that grows with the dark meter.
func _update_shake(delta: float) -> void:
	_kick = maxf(0.0, _kick - _kick_decay * delta)
	var amp := _kick + DARK_SHAKE * _dark * _dark + (HAUNT_SHAKE if _haunted() else 0.0)
	_camera.offset = _cam_base + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amp


func _dog_following() -> bool:
	return State.flag("dog_found") and not State.flag("dog_locked") and not State.flag("gave_dog")


## Fido trails you: he runs to within FOLLOW_GAP of you and waits there.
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
	# The gate's rect in street.tscn is its open size. Closed, it's a thin solid bar at the park end
	# (the hinge); opening swings it wide toward the house and lets you through.
	var gate := _street.garden_gate as Control
	gate.visible = true
	_gate_open_x = gate.position.x
	_gate_hinge_x = gate.position.x + gate.size.x
	var body := StaticBody2D.new()
	_gate_block = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(maxf(GATE_CLOSED_W, 200.0), 3000.0)
	_gate_block.shape = shape
	body.add_child(_gate_block)
	add_child(body)
	_gate_block.global_position = Vector2(_street.garden_gate_bar_x(), -1500.0)  # jakub: on the shut gate's bar
	_set_gate(State.flag("gate_open"), false)  # the courtyard starts shut
	# Back in the garden with Fido, gate still open: the boy weighs the two choices.  # martin
	add_trigger(GARDEN_X0, _garden_x1(), _dialogue.play.bind("garden_choice"),
			func() -> bool: return _dog_following() and State.flag("gate_open"))
	_old_man.active = false
	if State.flag("dog_locked") and not State.flag("gave_dog"):
		_old_man_thanks.call_deferred()  # restarted between locking Fido in and the thanks


## The button on the house wall opens and closes the gate (it starts closed).
## Closed again with Fido inside: he's home.
func _on_gate_button() -> void:
	var closing := State.flag("gate_open")
	State.set_flag("gate_open", not closing)
	_set_gate(not closing, true)
	AudioManager.play_sfx("objects/creak_02", -4.0)
	# jakub: you or Fido in the garden is enough (coming from the park he trails behind you, past the gate)
	if closing and _dog_following() and (_in_garden(_dog.global_position.x) or _in_garden(_player.global_position.x)):
		State.set_flag("dog_locked")
		_dog.run([{"walk": _kennel_x()}, {"face": 1}])
		_dialogue.play("gate_fido_home")
		# The neighbour hears it and comes out by himself: that's giving him the dog.
		_old_man.run([
			{"wait": 2.5},
			{"call": _dialogue.play.bind("old_man_commotion")},
			{"wait": 3.5},
			{"call": _old_man_thanks},
		])
	elif not closing and State.flag("dog_locked") and not State.flag("gave_dog"):
		State.set_flag("dog_locked", false)  # he follows you again
		_dialogue.play("gate_open")
	else:
		_dialogue.play("gate_closed" if closing else "gate_open")


## Open: wide and passable. Closed: a thin solid bar at the hinge. `swing` animates it.
func _set_gate(open: bool, swing: bool) -> void:
	var gate := _street.garden_gate as Control
	var left := _gate_open_x if open else _gate_hinge_x - GATE_CLOSED_W
	_gate_block.set_deferred("disabled", open)
	_street.set_garden_gate_open(open)
	if _gate_tween:
		_gate_tween.kill()
	if not swing:
		gate.position.x = left
		gate.size.x = _gate_hinge_x - left
		return
	_gate_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_gate_tween.tween_property(gate, "position:x", left, GATE_SWING)
	_gate_tween.tween_property(gate, "size:x", _gate_hinge_x - left, GATE_SWING)


## Where Fido sits when locked in: the middle of the kennel's drawing (street.tscn Kennel/Art,
## one centred copy across the Kennel rect), so it follows the kennel when it's moved.  # martin
func _kennel_x() -> float:
	var art := _street.kennel_art
	return art.global_position.x + (art.get_parent() as Control).size.x * 0.5


## The garden's park end: the shut gate's post, so the garden follows the gate when it's moved.  # martin
func _garden_x1() -> float:
	return _street.garden_gate_bar_x()


func _in_garden(x: float) -> bool:
	return x >= GARDEN_X0 and x <= _garden_x1()



## Fido is home: the old man comes out, thanks you and hands you the plush dog.
func _old_man_thanks() -> void:
	if State.flag("gave_dog"):
		return
	_old_man.global_position.x = DOOR_X
	AudioManager.play_sfx("objects/door_open")  # he comes out of his door
	_old_man.facing = 1 if _player.global_position.x >= DOOR_X else -1  # he looks at the boy
	State.set_flag("gave_dog")
	State.set_flag("has_plushie")
	_dialogue.play("old_man_fido")
	_old_man.run([{"show": DOOR_X}, {"wait": 14.0}, {"call": _take_plush}, {"hide": true}])
	_plush.global_position = Vector2(DOOR_X + 230.0 * _old_man.facing, -560.0)
	_plush.flip_h = _old_man.facing < 0
	_plush.visible = true
	_dog.run([{"wait": 5.0}, {"walk": DOOR_X + 40.0 * S}, {"face": -1}, {"wait": 9.0}, {"hide": true}])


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
		text += "The old man still whistles for Fido.\n(fakes: 0 / 1)"
	Story.deliver(3, not fake)  # martin: remember real/fake for the basement
	_end(text)


func _carrying_something() -> bool:
	return State.flag("has_plushie") or _dog_following()


# ---------------------------------------------------------------- OutsideLevel overrides

func _carried_item() -> String:
	var items: Array[String] = []
	if State.flag("has_candle"):
		items.append("candle")
	if _dog_following():
		items.append("Fido (following)")
	if State.flag("has_plushie"):
		items.append("plush dog")
	return "nothing" if items.is_empty() else ", ".join(items)


func _caught_line(npc: Node2D) -> String:
	return "eaten" if npc == null else super(npc)


## Something big moves in the park when you find Fido: the 16 s shoggoth/rumble, faded out after a few seconds.
func _rumble() -> void:
	var p := AudioManager.play_sfx("shoggoth/rumble", -2.0, 0.0)
	if not p:
		return
	var stream := p.stream
	var t := p.create_tween()
	t.tween_interval(2.0)
	t.tween_property(p, "volume_db", -60.0, 2.0)
	t.tween_callback(func() -> void:
		if p.stream == stream:
			p.stop())
