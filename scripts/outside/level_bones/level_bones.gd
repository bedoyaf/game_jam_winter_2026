extends OutsideLevel
## Act 2 "bones" level: west of your house, the doctor's clinic and the graveyard.
## Beats and layout: scripts/outside/level_bones/README.md. The stealth rules are in OutsideLevel,
## the town in the shared Street prefab; this script only adds act 2's people and props.
##
## Way there: switch off the clinic lamp so the doctor walks to relight it, slip past him from the
## bushes; pass the sleeping guard (his radio wakes him); scare the lookout with the tree's eyes;
## scare both projector audiences with a tentacle shadow; take the skull.
## Way back: the doctor sleeps in the dark; switch his lamp on to wake him, he trades his plastic skull for the real one.
##
## Set up in the editor: every NPC node (npc.gd) is found by itself. The doctor's bench is where
## he stands in the scene and his inspector view_range is how far he sees while sitting. Spots
## people walk to are the Marker2D nodes under Spots. Extra NPCs with a `behaviour` (e.g. the
## clinic Patrol) need no code.

const LINES := "res://content/dialogue/act2.json"  ## all act 2 lines

const HATCH_X := 230.0 * S
const SKULL_X := -4600.0 * S  ## dropped behind (left of) projector 2, past the wall

@export_group("People")
## Light radius of the doctor's candle when he walks to the switch.
@export var doctor_candle := 150.0 * S
## How far the guard sees once the radio wakes him (asleep he sees nothing).
@export var guard_view := 400.0 * S
@export var guard_flashlight := 300.0 * S
## Kids running off run away from the camera: seconds until they're gone, how small they get,
## and how fast their run cycle plays. Their feet stay on the ground line while they shrink;
## `vanish_rise` (world units, at the end) lifts them toward the horizon instead (0 = planted).
@export var vanish_time := 1.4
@export var vanish_scale := 0.3
@export var vanish_fps := 14.0
@export var vanish_rise := 0.0

var _doctor_busy := false
var _guard_awake := false
var _next_caught_line := ""

@onready var _street: Street = %Street
@onready var _doctor: Node2D = %Doctor
@onready var _guard: Node2D = %Guard
@onready var _watchman: Node2D = %Watchman  ## patrols the graveyard gate once the skull is taken
@onready var _pete: Node2D = %Pete
@onready var _cinema_1: Array[Node2D] = [%Ben, %Lucy]
@onready var _cinema_2: Array[Node2D] = [%Max, %Ivy, %Sam]
@onready var _projector_1: Projector = %Projector1
@onready var _projector_2: Projector = %Projector2
@onready var _radio: Node2D = %Radio
@onready var _tree_eyes: Node2D = %TreeEyes
@onready var _skull: Node2D = %Skull
@onready var _switch_spot: Marker2D = %SwitchSpot  ## where the doctor stands to relight his lamp
@onready var _bench_x: float = _doctor.global_position.x
@onready var _doctor_view: float = _doctor.view_range


func _ready() -> void:
	lines_file = LINES
	npcs.assign(get_tree().get_nodes_in_group("npc"))
	covers.assign(get_tree().get_nodes_in_group("cover"))  # Ctrl+D on a cover keeps its group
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
	_street.bench.visible = false  # the doctor draws his own chair (sitting frames + seat)
	_street.clinic_lamp.set_on(true)
	if State.flag("doctor_awake"):
		_doctor_wakes()
	elif State.flag("skull_taken"):
		_doctor_sleeps()
	else:
		_doctor_sits()
	add_trigger(_bench_x - 60.0 * S, _bench_x + 250.0 * S, _dialogue.play.bind("doctor_sees_skull"), _doctor_can_talk)
	add_interact(_bench_x + 40.0 * S, "Give the skull to the doctor", _give_skull, _doctor_can_take_skull)


## Way there: he sits under his lamp, watching the street.
func _doctor_sits() -> void:
	_doctor_busy = false
	_doctor.sleeping = false
	_doctor.candle_radius = 0.0
	_doctor.view_range = _doctor_view
	_doctor.facing = 1
	_doctor.run([{"wait": 3.0}, {"say": "doctor_sad"}, {"wait": 9.0}], true)


## The light switch: he gets up with a candle, walks to the switch and relights his lamp.
## On the way back he sleeps in the dark: switching his lamp on wakes him.
func _on_light_switch() -> void:
	if State.flag("skull_taken"):
		if not State.flag("doctor_awake"):
			_wake_doctor()
		return
	if _doctor_busy or not _street.clinic_lamp.enabled:
		return
	_doctor_busy = true
	_street.clinic_lamp.set_on(false)
	AudioManager.play_sfx("objects/lamp_switch_%02d" % randi_range(1, 2), -4.0)
	_doctor.run([
		{"say": "doctor_dark"},
		{"wait": 1.2},
		{"call": func() -> void: _doctor.candle_radius = doctor_candle},
		{"walk": _switch_spot.global_position.x},
		{"face": 1},
		{"wait": 1.5},
		{"call": _relight},
		{"wait": 0.5},
		{"walk": _bench_x},
		{"face": 1},
		{"call": _doctor_sits},
	])


func _relight() -> void:
	_street.clinic_lamp.set_on(true)
	AudioManager.play_sfx("objects/lamp_switch_%02d" % randi_range(1, 2), -4.0)
	_dialogue.play("doctor_relit")


## Way back: asleep on his bench in the dark, his lamp off (sees nothing).
func _doctor_sleeps() -> void:
	_doctor_busy = false
	_doctor.sleeping = true
	_street.clinic_lamp.set_on(false)
	_doctor.candle_radius = 0.0
	_doctor.view_range = 0.0
	_doctor.global_position.x = _bench_x
	_doctor.facing = 1
	_doctor.run([{"wait": 2.0}, {"say": "doctor_snore"}, {"wait": 6.0}], true)


## The good deed starts with a signal, like the girl's lamp in act 1: the light shines on him.
func _wake_doctor() -> void:
	State.set_flag("doctor_awake")
	_street.clinic_lamp.set_on(true)
	AudioManager.play_sfx("objects/lamp_switch_%02d" % randi_range(1, 2), -4.0)
	_dialogue.play("doctor_woken")
	_doctor_wakes()


## Awake and friendly: he only wants to talk.
func _doctor_wakes() -> void:
	_doctor.sleeping = false
	_doctor.candle_radius = 0.0
	_doctor.view_range = 0.0
	_doctor.global_position.x = _bench_x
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
	if State.flag("skull_taken"):
		_watchman_patrols()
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
	if _guard_awake or State.flag("skull_taken"):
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
	_guard.view_range = guard_view
	_guard.candle_radius = guard_flashlight
	_guard.facing = 0  # both ways


## Way back: the racket woke the guard for good. He leaves his booth (the sleeping Guard node hides,
## the Watchman node takes over; same "Guard" speaker), switches his radio off and walks between
## the Watchman's PointA/PointB markers by the gate with a flashlight, grumbling; slip past behind
## him, or crouch in the GateBushes.
func _watchman_patrols() -> void:
	_guard.active = false
	_guard.run([])
	_radio_off()
	_watchman.active = true
	var xs: Array[float] = []
	for m in _watchman.get_children():
		if m is Marker2D:
			xs.append(m.global_position.x)
	if xs.size() < 2:
		push_warning("Watchman needs two Marker2D children (PointA, PointB)")
		return
	_watchman.run([
		{"walk": xs[0]}, {"wait": 1.5}, {"say": "watchman_grumble_1"},
		{"walk": xs[1]}, {"wait": 1.5}, {"say": "watchman_grumble_2"},
	], true)


## The radio's red light goes dark and the tentacle can't use it any more.
func _radio_off() -> void:
	(%RadioTarget as TentacleTarget).enabled = false
	(%DotShine as LightSource).enabled = false
	%DotUnlit.visible = false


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
	_flee([_pete], 1.2)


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
	_flee(kids, 1.0)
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
	_watchman_patrols()
	get_tree().create_timer(5.0).timeout.connect(_dialogue.play.bind("watchman_arrives"))  # after the skull line


## Running away: they stop watching and, one after another, run off into the distance (away from
## the camera, at 90 degrees to the street): they shrink on the spot, feet on the ground, and fade.
func _flee(people: Array[Node2D], delay: float) -> void:
	for i in people.size():
		var who := people[i]
		who.view_range = 0.0
		who.run([{"wait": delay + 0.3 * i}, {"call": _walk_away.bind(who)}])


func _walk_away(who: Node2D) -> void:
	# Their frames are a bounce/run cycle: a quick patter while they go (they don't move in x).
	who.idle_fps = vanish_fps
	who.move_fps = vanish_fps
	var tw := create_tween().set_parallel()
	# Running off at a steady pace looks like shrinking fast at first, then slower (perspective).
	tw.tween_method(_set_distance.bind(who, who.position.y), 1.0, vanish_scale, vanish_time) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Gone quickly once small: fade over the second half.
	tw.tween_property(who, "modulate:a", 0.0, vanish_time * 0.5).set_delay(vanish_time * 0.5) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void: who.active = false)


## How far off a fleeing kid is, as their scale: the node's origin is the feet, so they shrink
## standing on the ground (plus `vanish_rise` toward the horizon, if set).
func _set_distance(s: float, who: Node2D, ground_y: float) -> void:
	who.scale = Vector2.ONE * s
	who.position.y = ground_y - vanish_rise * (1.0 - s) / (1.0 - vanish_scale)


# ---------------------------------------------------------------- end

func _deliver() -> void:
	var fake := State.flag("has_plastic_skull")
	var text := "You give the bogeyman the %s.\n\"…BONES. GOOD.\"\n\n" % ("PLASTIC SKULL" if fake else "SKULL")
	if fake:
		text += "It couldn't tell the difference.\nGood deed done (fakes: 1 / 1)."
	else:
		text += "Mr. Bones is still missing his head.\n(fakes: 0 / 1)"
	Story.deliver(2, not fake)  # martin: remember real/fake for the basement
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


## More lenient than the base rule: an NPC has to see you for its `notice_time` first.
func npc_sees(npc: Node2D, p: Vector2) -> bool:
	return npc.notices(super(npc, p))


func _caught_line(npc: Node2D) -> String:
	if not _next_caught_line.is_empty():
		return _next_caught_line
	if npc == _pete or npc in _cinema_1 or npc in _cinema_2:
		return "caught_kid"
	return super(npc)
