extends OutsideLevel
## Act 2 "bones" level: west of your house, the doctor's clinic and the graveyard.
## Beats and layout: scripts/outside/level_bones/README.md. The stealth rules are in OutsideLevel,
## the town in the shared Street prefab; this script only adds act 2's people and props.
##
## Way there: switch off the clinic lamp so the doctor walks to relight it, slip past him from the
## bushes; pass the sleeping guard (his radio wakes him); scare the lookout with the tree's eyes;
## scare both projector audiences with a tentacle shadow; take the skull.
## Way back: ring the clinic doorbell, the sleepy doctor trades his plastic skull for the real one.

const LINES := "res://content/dialogue/act2.json"  ## all act 2 lines

const HATCH_X := 230.0 * S
const SWITCH_STAND_X := -585.0 * S  ## where the doctor stands to relight his lamp
const BENCH_X := -1085.0 * S
const PETE_RUN_X := -3000.0 * S
const CINEMA_1_RUN_X := -3700.0 * S
const CINEMA_2_RUN_X := -4700.0 * S
const SKULL_X := -4600.0 * S  ## dropped behind (left of) projector 2, past the wall

const DOCTOR_VIEW := 700.0 * S
const DOCTOR_CANDLE := 150.0 * S
const GUARD_VIEW := 400.0 * S
const GUARD_FLASHLIGHT := 300.0 * S
const RUN_SPEED := 2600.0

var _doctor_busy := false
var _guard_awake := false
var _next_caught_line := ""

@onready var _street: Street = %Street
@onready var _doctor: Node2D = %Doctor
@onready var _guard: Node2D = %Guard
@onready var _pete: Node2D = %Pete
@onready var _cinema_1: Array[Node2D] = [%Ben, %Lucy]
@onready var _cinema_2: Array[Node2D] = [%Max, %Ivy, %Sam]
@onready var _projector_1: Projector = %Projector1
@onready var _projector_2: Projector = %Projector2
@onready var _radio: Node2D = %Radio
@onready var _tree_eyes: Node2D = %TreeEyes
@onready var _skull: Node2D = %Skull


func _ready() -> void:
	lines_file = LINES
	npcs = [_doctor, _guard, _pete]
	npcs.append_array(_cinema_1)
	npcs.append_array(_cinema_2)
	covers = [_street.clinic_bushes, _street.lookout_graves, %Crates, _street.grave_wall]
	super()


func _build_level() -> void:
	_dialogue.add_speaker("Radio", _radio, Vector2(0.0, -20.0 * S))
	add_interact(HATCH_X, "Give the bogeyman what you carry", _deliver, _carrying_something)
	_build_clinic()
	_build_graveyard()
	_build_cinemas()
	for id in ["clinic", "gate", "cinema", "wall"]:
		add_checkpoint(id)


# ---------------------------------------------------------------- clinic (beat 1, way back: beat 7)

func _build_clinic() -> void:
	_street.light_switch.activated.connect(_on_light_switch)
	_street.doorbell.activated.connect(_on_doorbell)
	_street.clinic_lamp.set_on(true)
	if State.flag("doctor_awake"):
		_doctor_wakes()
	elif State.flag("skull_taken"):
		_doctor_sleeps()
	else:
		_doctor_sits()
	add_trigger(BENCH_X - 60.0 * S, BENCH_X + 250.0 * S, _dialogue.play.bind("doctor_sees_skull"), _doctor_can_talk)
	add_interact(BENCH_X + 40.0 * S, "Give the skull to the doctor", _give_skull, _doctor_can_take_skull)


## Way there: he sits under his lamp, watching the street.
func _doctor_sits() -> void:
	_doctor_busy = false
	_doctor.candle_radius = 0.0
	_doctor.view_range = DOCTOR_VIEW
	_doctor.facing = 1
	_doctor.run([{"wait": 3.0}, {"say": "doctor_sad"}, {"wait": 9.0}], true)


## The light switch: he gets up with a candle, walks to the switch and relights his lamp.
func _on_light_switch() -> void:
	if State.flag("skull_taken") or _doctor_busy or not _street.clinic_lamp.enabled:
		return
	_doctor_busy = true
	_street.clinic_lamp.set_on(false)
	AudioManager.play_sfx("objects/lamp_switch_%02d" % randi_range(1, 2), -4.0)
	_doctor.run([
		{"say": "doctor_dark"},
		{"wait": 1.2},
		{"call": func() -> void: _doctor.candle_radius = DOCTOR_CANDLE},
		{"walk": SWITCH_STAND_X},
		{"face": 1},
		{"wait": 1.5},
		{"call": _relight},
		{"wait": 0.5},
		{"walk": BENCH_X},
		{"face": 1},
		{"call": _doctor_sits},
	])


func _relight() -> void:
	_street.clinic_lamp.set_on(true)
	AudioManager.play_sfx("objects/lamp_switch_%02d" % randi_range(1, 2), -4.0)
	_dialogue.play("doctor_relit")


## Way back: asleep on his bench (sees nothing).
func _doctor_sleeps() -> void:
	_doctor_busy = false
	_doctor.candle_radius = 0.0
	_doctor.view_range = 0.0
	_doctor.global_position.x = BENCH_X
	_doctor.facing = 1
	_doctor.run([{"wait": 2.0}, {"say": "doctor_snore"}, {"wait": 6.0}], true)


## The good deed starts with a signal, like the girl's lamp in act 1.
func _on_doorbell() -> void:
	AudioManager.play_sfx("objects/lamp_switch_01", 0.0)  # TODO: a real doorbell sound
	if not State.flag("skull_taken") or State.flag("doctor_awake"):
		return
	State.set_flag("doctor_awake")
	_dialogue.play("doorbell")
	_doctor_wakes()


## Awake and friendly: he only wants to talk.
func _doctor_wakes() -> void:
	_doctor.candle_radius = 0.0
	_doctor.view_range = 0.0
	_doctor.global_position.x = BENCH_X
	_doctor.facing = 1
	_doctor.run([])


func _give_skull() -> void:
	State.set_flag("has_skull", false)
	State.set_flag("has_plastic_skull")
	State.set_flag("gave_skull")
	AudioManager.play_sfx("objects/book_give")
	_dialogue.play("give_skull")


# ---------------------------------------------------------------- graveyard: guard, lookout (beats 2-3)

func _build_graveyard() -> void:
	(%RadioTarget as TentacleTarget).activated.connect(_on_radio)
	_guard_sleeps()
	(%EyesTarget as TentacleTarget).activated.connect(_on_tree_eyes)
	if State.flag("pete_fled"):
		_pete.active = false
	else:
		add_trigger(-2300.0 * S, -2200.0 * S, _dialogue.play.bind("pete_alone"))


func _guard_sleeps() -> void:
	_guard_awake = false
	_guard.view_range = 0.0
	_guard.candle_radius = 0.0
	_guard.facing = -1
	_guard.run([{"wait": 2.0}, {"say": "guard_snore"}, {"wait": 5.0}], true)


## The lesson: not everything should be touched. The radio wakes him and he looks around.
func _on_radio() -> void:
	if _guard_awake:
		return
	_guard_awake = true
	_dialogue.play("radio_on")
	_guard.run([
		{"wait": 0.7},
		{"call": _guard_wakes},
		{"say": "guard_wake"},
		{"wait": 4.0},
		{"call": _guard_sleeps},
	])


func _guard_wakes() -> void:
	_guard.view_range = GUARD_VIEW
	_guard.candle_radius = GUARD_FLASHLIGHT
	_guard.facing = 0  # both ways


## The tree's eyes open: the lookout drops everything and runs.
func _on_tree_eyes() -> void:
	AudioManager.play_sfx("objects/creak_03")
	var tw := create_tween()
	tw.tween_property(_tree_eyes, "scale", Vector2(1.6, 1.6), 0.15)
	tw.tween_property(_tree_eyes, "scale", Vector2.ONE, 0.6)
	if State.flag("pete_fled") or not _pete.active:
		return
	State.set_flag("pete_fled")
	_dialogue.play("pete_scared")
	_flee([_pete], PETE_RUN_X, 1.2)


# ---------------------------------------------------------------- graveyard cinemas, skull (beats 4-6)

func _build_cinemas() -> void:
	for n in [1, 2]:
		var kids: Array[Node2D] = _cinema_1 if n == 1 else _cinema_2
		var projector: Projector = _projector_1 if n == 1 else _projector_2
		if State.flag("cinema_%d_fled" % n):
			for kid in kids:
				kid.active = false
			continue
		projector.toggled.connect(_on_projector_toggled.bind(kids[0], "projector_off_%d" % n))
		projector.shadow_cast.connect(_on_shadow.bind(n))
	add_trigger(-3050.0 * S, -2950.0 * S, _dialogue.play.bind("cinema_1"), _not_flag.bind("cinema_1_fled"))
	add_trigger(-3230.0 * S, -3090.0 * S, _dialogue.play.bind("hint_shadow"), _not_flag.bind("cinema_1_fled"))
	add_trigger(-3800.0 * S, -3700.0 * S, _dialogue.play.bind("cinema_2"), _not_flag.bind("cinema_2_fled"))
	_street.grave_lamp_2.toggled.connect(_on_grave_lamp_2)
	_skull.visible = State.flag("cinema_2_fled") and not State.flag("skull_taken")
	add_interact(SKULL_X, "Take the skull", _take_skull, _skull_can_be_taken)


## Switching the film off: the kids turn around and see you.
func _on_projector_toggled(on: bool, kid: Node2D, line: String) -> void:
	if on or not kid.active or _frozen:
		return
	_next_caught_line = line
	_caught(kid)


## The shadow on the screen: the audience runs.
func _on_shadow(n: int) -> void:
	var kids: Array[Node2D] = _cinema_1 if n == 1 else _cinema_2
	if State.flag("cinema_%d_fled" % n) or not kids[0].active:
		return
	State.set_flag("cinema_%d_fled" % n)
	_dialogue.play("shadow_%d" % n)
	_flee(kids, CINEMA_1_RUN_X if n == 1 else CINEMA_2_RUN_X, 1.0)
	if n == 2:
		_skull.visible = true  # Max drops it


func _on_grave_lamp_2(on: bool) -> void:
	if not on and _cinema_2[0].active and not State.flag("cinema_2_fled"):
		_dialogue.play("lamp_2_off")


func _take_skull() -> void:
	State.set_flag("skull_taken")
	State.set_flag("has_skull")
	_skull.visible = false
	AudioManager.play_sfx("objects/book_take")
	_dialogue.play("skull_taken")
	_doctor_sleeps()  # far away by now: he dozes off on his bench


## Running away: they stop watching, run to `x` one after another and disappear.
func _flee(people: Array[Node2D], x: float, delay: float) -> void:
	for i in people.size():
		var who := people[i]
		who.view_range = 0.0
		who.speed = RUN_SPEED
		who.run([{"wait": delay + 0.3 * i}, {"walk": x - signf(x - who.global_position.x) * 60.0 * S * i}, {"hide": true}])


# ---------------------------------------------------------------- end

func _deliver() -> void:
	var fake := State.flag("has_plastic_skull")
	var text := "You give the bogeyman the %s.\n\"…BONES. GOOD.\"\n\n" % ("PLASTIC SKULL" if fake else "SKULL")
	if fake:
		text += "It couldn't tell the difference.\nGood deed done (fakes: 1 / 1)."
	else:
		text += "Mr. Bones is still missing his head.\n(fakes: 0 / 1)"
	_end(text)


# ---------------------------------------------------------------- conditions

func _carrying_something() -> bool:
	return State.flag("has_skull") or State.flag("has_plastic_skull")


func _skull_can_be_taken() -> bool:
	return State.flag("cinema_2_fled") and not State.flag("skull_taken")


func _doctor_can_talk() -> bool:
	return State.flag("doctor_awake") and State.flag("has_skull")


func _doctor_can_take_skull() -> bool:
	return _doctor_can_talk() and _dialogue.has_heard("doctor_sees_skull")


# ---------------------------------------------------------------- OutsideLevel overrides

func _carried_item() -> String:
	if State.flag("has_skull"):
		return "human skull"
	if State.flag("has_plastic_skull"):
		return "plastic skull"
	return "nothing"


func _caught_line(npc: Node2D) -> String:
	if not _next_caught_line.is_empty():
		return _next_caught_line
	if npc == _pete or npc in _cinema_1 or npc in _cinema_2:
		return "caught_kid"
	return super(npc)
