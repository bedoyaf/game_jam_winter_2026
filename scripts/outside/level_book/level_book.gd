extends OutsideLevel
## Act 1 "book" level: the street and the old man's house, from Jakub's prototype
## (doc/act1_impl_jakub.md), rebuilt with the real player, LightSource/Lamp lights and the tentacle.
##
## The stealth rules (lit, caught, checkpoints, triggers, interacts, HUD) are in OutsideLevel
## (scripts/outside/outside_level.gd), shared with the other acts.
## The house interior sits at x + HOUSE, to the right of the street; doors teleport between them.
## The street itself is the shared Street prefab (scripts/outside/street/README.md); act 1's parts
## of it (window man, bounds) live in this scene.

const LINES := "res://content/dialogue/act1.json"  ## all act 1 lines (Jakub)

const HOUSE := 3000.0 * S
const FLICKERS_NEEDED := 3

# street
const HATCH_X := 230.0 * S
const GIRL_WINDOW_X := 530.0 * S
const OLD_MAN_WINDOW_X := 1272.0 * S  # just right of the window's middle bar, so the bar doesn't hide him  # jakub
const DOOR_X := 1365.0 * S
# house
const FRONT_DOOR_X := HOUSE + 40.0 * S
const KITCHEN_DOOR_X := HOUSE + 150.0 * S  # the kitchen doorway (where the radio is)  # jakub
const RADIO_X := HOUSE + 150.0 * S  # one room now: the dark entrance corner, radio, doctor, then the study
const CHAIR_X := HOUSE + 300.0 * S
const FLOOR_LAMP_X := HOUSE + 340.0 * S
const SHELF_X := HOUSE + 455.0 * S
const STUDY_ENTRY_X := HOUSE + 415.0 * S
const WINDOW_X := HOUSE + 720.0 * S

var _flickers := 0
var _radio_busy := false
var _crouch_hint_done := false
var _tentacle_hint_done := false

@onready var _street: Street = %Street
@onready var _bedside: Lamp = _street.bedside
@onready var _girl_window_light: LightSource = _street.girl_window_light
@onready var _porch: Lamp = _street.porch
@onready var _window_man: Node2D = %WindowMan
@onready var _study_sash: Node2D = %StudySash  ## the study window's lower sash  # jakub
@onready var _study_moon: LightSource = %StudyMoon  ## moonlight through the open window  # jakub
@onready var _floor_lamp: Lamp = %FloorLamp
@onready var _desk_lamp: Lamp = %DeskLamp
@onready var _radio_target: TentacleTarget = %RadioTarget
@onready var _doctor: Node2D = %Doctor
@onready var _study_man: Node2D = %StudyMan
@onready var _book: CanvasItem = %Book


func _ready() -> void:
	lines_file = LINES
	npcs = [_window_man, _doctor, _study_man]
	covers = [_street.hedge, %Desk]
	super()


## Lines are ids in act1.json; NPC "say" steps pass ids too.
func _build_level() -> void:
	_street.trap_bush.visible = false  # act 3's park overlaps the house interior
	# The old man's garden gate stays shut in act 1 (the street ends there, see Bounds/Right).
	var gate := _street.garden_gate as Control
	gate.visible = true
	gate.position.x += gate.size.x - 120.0  # closed: a thin bar at its park end, as in act 3
	gate.size.x = 120.0
	_street.set_gate_button_shown(false)  # locked for good in act 1: no button yet (act 3 has it)  # jakub
	for who in ["Girl", "Mother"]:
		_dialogue.add_speaker(who, _girl_window_light, Vector2(0.0, -40.0 * S))
	_build_street()
	_build_house()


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
	if not State.flag("entered_house"):  # once you were inside, he stops watching the street
		_window_man.run([
			{"wait": 2.0},
			{"call": _street.set_old_man_lights.bind(true)},
			{"show": OLD_MAN_WINDOW_X},
			{"say": "window_buddy"},
			{"wait": 2.5},
			{"hide": true},
			{"call": _street.set_old_man_lights.bind(false)},
			{"wait": 5.0},
			{"call": _street.set_old_man_lights.bind(true)},
			{"show": OLD_MAN_WINDOW_X},
			{"say": "window_whistle"},
			{"wait": 2.5},
			{"hide": true},
			{"call": _street.set_old_man_lights.bind(false)},
			{"wait": 3.0},
		], true)


func _girl_way_there() -> void:
	_dialogue.play("girl_way_there")


func _girl_awake_hint() -> void:
	_dialogue.play("girl_awake")


## The good-deed signal: flicker her bedside lamp until she comes to the window.
func _on_bedside_toggled(_on: bool) -> void:
	if not _girl_waiting_for_signal():
		return
	_flickers += 1
	if _flickers == 1:
		_dialogue.play("flicker_1")
	elif _flickers == 2:
		_dialogue.play("flicker_2")
	elif _flickers >= FLICKERS_NEEDED:
		State.set_flag("girl_window_open")
		_girl_window_light.enabled = true
		_dialogue.play("flicker_3")


func _girl_way_back() -> void:
	_dialogue.play("girl_sees_book" if State.flag("has_book") else "girl_sees_you")


func _give_book() -> void:
	State.set_flag("has_book", false)
	State.set_flag("has_comic")
	State.set_flag("gave_book")
	AudioManager.play_sfx("objects/book_give")
	_dialogue.play("give_book")


func _on_porch_toggled(on: bool) -> void:
	if not on and _window_man.active:
		_dialogue.play("porch_bulb")


## End of act 1 (the real game hands this to Martin's basement).
func _deliver() -> void:
	var fake := State.flag("has_comic")
	var text := "You give the bogeyman the %s.\n\"…FAIRY TALES. GOOD.\"\n\n" % ("COMIC" if fake else "BOOK")
	if fake:
		text += "It couldn't tell the difference.\nGood deed done (fakes: 1 / 1)."
	else:
		text += "The girl still can't sleep.\n(fakes: 0 / 1)"
	Story.deliver(1, not fake)  # martin: remember real/fake for the basement
	_end(text)


# ---------------------------------------------------------------- house (beats 4–6)

func _build_house() -> void:
	add_interact(FRONT_DOOR_X, "Leave by the front door", _teleport.bind("porch"))
	add_trigger(HOUSE + 50.0 * S, HOUSE + 120.0 * S, _overhear)  # "once" in act1.json; in the dark corner
	add_checkpoint("living_room")
	_radio_target.activated.connect(_on_radio)
	_floor_lamp.toggled.connect(_on_floor_lamp)
	add_checkpoint("study")
	_book.visible = not State.flag("book_taken")
	add_interact(SHELF_X, "Take the fairy-tale book", _take_book, _not_flag.bind("book_taken"))
	_sash_shut_y = _study_sash.position.y  # jakub
	_set_window_open(State.flag("window_open"), false)  # jakub
	add_interact(WINDOW_X, "Climb out of the window", _teleport.bind("side_yard", "objects/creak_01"), _has_flag.bind("window_open"))
	_study_man.active = false


func _overhear() -> void:
	_dialogue.play("overhear")


func _on_radio() -> void:
	if _radio_busy or not _doctor.active or not _doctor.is_idle():
		return
	_radio_busy = true
	play_radio_music(_radio_target.global_position)  # music until the doctor switches it off  # jakub
	_dialogue.play("radio")  # the doctor's line (pauses the overhear talk)
	_doctor.run([
		{"wait": 0.8},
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
	stop_radio_music()
	_dialogue.play("radio_off")
	_dialogue.resume("overhear")  # paused by "radio" (act1.json); continues after "There. Quiet."


## The trap: snuffing the floor lamp doesn't help, he just turns it back on.
func _on_floor_lamp(on: bool) -> void:
	if on or not _doctor.active or not _doctor.is_idle():
		return
	_doctor.run([
		{"say": "floor_lamp_fuses"},
		{"wait": 1.0},
		{"walk": FLOOR_LAMP_X},
		{"face": 1},
		{"wait": 1.0},
		{"call": _floor_lamp.set_on.bind(true)},
		{"call": _dialogue.resume.bind("overhear")},  # paused by "floor_lamp_fuses"
		{"walk": CHAIR_X},
		{"face": -1},
	])


func _take_book() -> void:
	State.set_flag("book_taken")
	State.set_flag("has_book")
	_book.visible = false
	AudioManager.play_sfx("objects/book_take")
	_dialogue.play("book_missed")
	# jakub: he comes out of the kitchen doorway and rushes to the study (arriving ~3 s after, as
	# before), then shuffles to the shelf; he leaves the same way.
	var hurry := func(on: bool) -> void: _study_man.set("hurry", on)
	_study_man.run([
		{"wait": 1.0},
		{"show": KITCHEN_DOOR_X},
		{"face": 1},
		{"call": hurry.bind(true)},
		{"walk": STUDY_ENTRY_X},
		{"call": hurry.bind(false)},
		{"walk": SHELF_X},
		{"wait": 1.0},
		{"say": "study_gone"},
		{"wait": 2.0},
		{"say": "study_doubt"},
		{"wait": 1.5},
		{"walk": WINDOW_X - 10.0 * S},
		{"say": "study_stuffy"},
		{"wait": 1.0},
		{"call": _open_window},
		{"walk": STUDY_ENTRY_X},
		{"call": hurry.bind(true)},
		{"walk": KITCHEN_DOOR_X},
		{"call": hurry.bind(false)},
		{"hide": true},
	])


func _open_window() -> void:
	State.set_flag("window_open")
	AudioManager.play_sfx("objects/window_latch")
	AudioManager.play_sfx("objects/creak_02", -4.0)
	_set_window_open(true, true)  # jakub
	_dialogue.play("window_open")


# jakub: the lower sash slides up in front of the upper one, then the moonlight comes in.
const SASH_LIFT := 250.0  ## world units the lower sash rises when open
const MOON_ENERGY := 1.6
var _sash_shut_y := 0.0


func _set_window_open(open: bool, animate: bool) -> void:
	var y := _sash_shut_y - SASH_LIFT if open else _sash_shut_y
	_study_moon.enabled = open
	if not animate:
		_study_sash.position.y = y
		_study_moon.energy = MOON_ENERGY
		return
	_study_moon.energy = 0.0
	var tw := create_tween()
	tw.tween_property(_study_sash, "position:y", y, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_study_moon, "energy", MOON_ENERGY, 1.5)


# ---------------------------------------------------------------- conditions

func _carrying_something() -> bool:
	return State.flag("has_book") or State.flag("has_comic")


func _girl_waiting_for_signal() -> bool:
	return State.flag("book_taken") and not State.flag("girl_window_open")


func _girl_can_talk() -> bool:
	return State.flag("girl_window_open") and not State.flag("gave_book")


func _girl_can_take_book() -> bool:
	# Only once she has asked for it (the end of girl_sees_book).
	return State.flag("girl_window_open") and State.flag("has_book") and not State.flag("gave_book") \
			and _dialogue.has_heard("girl_sees_book")


# ---------------------------------------------------------------- OutsideLevel overrides

func _is_indoors(x: float) -> bool:
	return x >= HOUSE - 500.0 * S


func _carried_item() -> String:
	if State.flag("has_book"):
		return "fairy-tale book"
	if State.flag("has_comic"):
		return "girl's comic"
	return "nothing"


func _before_teleport(id: String) -> void:
	if id == "front":
		State.set_flag("entered_house")  # saved with the "front" checkpoint
		_window_man.run([])  # he's inside now: no more window checks
		_window_man.active = false


## Hints from doc/act1_jakub.md: crouch when the old man first shows up, tentacle near the porch lamp.
func _check_hints() -> void:
	if not _crouch_hint_done and _window_man.active:
		_crouch_hint_done = true
		_dialogue.play("hint_crouch")
	if not _tentacle_hint_done and _porch.enabled \
			and _tentacle.global_position.distance_to(_porch.global_position) <= _tentacle.reach:
		_tentacle_hint_done = true
		_dialogue.play("hint_tentacle")
