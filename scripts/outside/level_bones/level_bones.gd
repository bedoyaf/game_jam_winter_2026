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
const SKULL_X := -4600.0 * S  ## dropped behind (left of) projector 2, past the graveyard bushes
## Last cinema, way there: you're drawn in front of the graveyard bushes (above their z_index 2),
## the kids and projector behind them. Holding the skull you're back behind the bushes, in the
## projector's layer, so its beam throws your shadow on the way back.
const FRONT_Z := 3

@export_group("People")
## Light radius of the doctor's candle when he walks to the switch.
@export var doctor_candle := 150.0 * S
## How fast the doctor walks to the light switch and back, compared with his normal walk.
@export_range(0.3, 1.0, 0.05) var doctor_switch_pace := 0.75
## How far the guard sees once the radio wakes him (asleep he sees nothing).
@export var guard_view := 400.0 * S
@export var guard_flashlight := 300.0 * S
## Kids running off dash left, faster than you can follow, and fade out: their speed (world
## units/s; you walk at about 3000), seconds until they're gone, and how fast their frames play.
@export var flee_speed := 7000.0
@export var flee_time := 1.4
@export var flee_fps := 14.0

## World units from the doctor at which he's on screen: from there on he talks (way there).
const DOCTOR_SEEN := 4400.0
## The booth guard leans on his booth: dozing, or awake (the radio woke him).  # jakub
const GUARD_LEAN_SLEEPING: Array[Texture2D] = [preload("res://content/sprites/outside/npcs/guard/guard_leaning_sleeping.png")]
const GUARD_LEAN_AWAKE: Array[Texture2D] = [preload("res://content/sprites/outside/npcs/guard/guard_leaning_awake.png")]

var _doctor_busy := false
var _doctor_seen := false  # the player has seen him (he only starts talking then)
var _guard_awake := false
var _next_caught_line := ""
var _watchman_quiet_until := 0  # Time msec: no patrol grumbles before this  # filip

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
@onready var _doctor_speed: float = _doctor.speed
@onready var _doctor_fps: float = _doctor.move_fps


func _ready() -> void:
	lines_file = LINES
	npcs.assign(get_tree().get_nodes_in_group("npc"))
	covers.assign(get_tree().get_nodes_in_group("cover"))  # Ctrl+D on a cover keeps its group
	super()


func _build_level() -> void:
	add_interact(HATCH_X, "Give the bogeyman what you carry", _deliver, _carrying_something)
	_build_clinic()
	_build_graveyard()
	_build_cinemas()
	for id in ["patrol", "clinic", "gate", "cinema", "wall"]:  # jakub: "patrol" = past the patrol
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
	add_trigger(_bench_x - DOCTOR_SEEN, _bench_x + DOCTOR_SEEN, _on_doctor_seen)
	add_trigger(_bench_x - 60.0 * S, _bench_x + 250.0 * S, _dialogue.play.bind("doctor_sees_skull"), _doctor_can_talk)
	add_interact(_bench_x + 40.0 * S, "Give the skull to the doctor", _give_skull, _doctor_can_take_skull)


## Way there: he sits under his lamp, watching the street.
func _doctor_sits() -> void:
	_doctor_pace(1.0)
	_doctor_busy = false
	_doctor.sleeping = false
	_doctor.candle_radius = 0.0
	_doctor.view_range = _doctor_view
	_doctor.facing = 1
	if _doctor_seen:
		_doctor_talks()
	else:
		_doctor.run([])  # quiet until the player sees him (_on_doctor_seen)


## He comes into view: on the way there he starts his sad talk at once.
func _on_doctor_seen() -> void:
	_doctor_seen = true
	if not _doctor_busy and not State.flag("skull_taken") and not State.flag("doctor_awake"):
		_doctor_talks()


func _doctor_talks() -> void:
	_doctor.run([{"say": "doctor_sad"}, {"wait": 9.0}], true)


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
		{"call": _doctor_pace.bind(doctor_switch_pace)},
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
	_doctor.candle_radius = 0.0  # his lamp is back: he blows the candle out for the walk back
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
	stop_radio_music()  # he switches it off before he dozes off again
	_guard.view_range = 0.0
	_guard.candle_radius = 0.0
	_guard.facing = -1
	_guard.idle_frames = GUARD_LEAN_SLEEPING  # jakub
	_guard.run([{"wait": 2.0}, {"say": "guard_snore"}, {"wait": 5.0}], true)


## The lesson: not everything should be touched. The radio wakes him and he looks around.
func _on_radio() -> void:
	if _guard_awake or State.flag("skull_taken"):
		return
	_guard_awake = true
	AudioManager.play_sfx("objects/switch_radio")
	play_radio_music(_radio.global_position)  # music, until he switches it off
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
	_guard.idle_frames = GUARD_LEAN_AWAKE  # jakub


## Way back: the racket woke the guard for good. He leaves his booth (the sleeping Guard node hides,
## the Watchman node takes over; same "Guard" speaker), switches his radio off and walks between
## the Watchman's PointA/PointB markers by the gate with a flashlight, grumbling; slip past behind
## him, or crouch in the GateBushes.
## `quiet_for`: seconds before his first grumble (right after the skull is taken, the graveyard is big).  # filip
func _watchman_patrols(quiet_for := 0.0) -> void:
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
	var loop := [
		{"walk": xs[0]}, {"wait": 1.5}, {"call": _grumble.bind("watchman_grumble_1")},
		{"walk": xs[1]}, {"wait": 1.5}, {"call": _grumble.bind("watchman_grumble_2")},
	]
	_watchman_quiet_until = Time.get_ticks_msec() + int(quiet_for * 1000.0)
	_watchman.run(loop, true)  # he walks at once; only his lines wait


## The radio's red light goes dark and the tentacle can't use it any more.
func _radio_off() -> void:
	stop_radio_music()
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
	_watchman_patrols(7.0)
	get_tree().create_timer(7.0).timeout.connect(_dialogue.play.bind("watchman_arrives"))  # filip: 7 s, the graveyard is big


## Running away: they stop watching and, one after another, dash off to the left and fade out.
func _flee(people: Array[Node2D], delay: float) -> void:
	for i in people.size():
		var who := people[i]
		who.view_range = 0.0
		who.run([{"wait": delay + 0.3 * i}, {"call": _run_off.bind(who)}])


func _run_off(who: Node2D) -> void:
	who.facing = -1
	who.idle_fps = flee_fps
	who.move_fps = flee_fps
	var tw := create_tween().set_parallel()
	# Speeding up from a standing start; on average flee_speed, far faster than you walk.
	tw.tween_property(who, "position:x", who.position.x - flee_speed * flee_time, flee_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(who, "modulate:a", 0.0, flee_time * 0.5).set_delay(flee_time * 0.5)
	tw.chain().tween_callback(func() -> void: who.active = false)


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

func _process(delta: float) -> void:
	super(delta)
	# Switch layers just past the bushes' right end, so you never pop through a bush.
	var front := not State.flag("skull_taken") \
			and _player.global_position.x < _street.grave_wall.get_global_rect().end.x + 60.0 * S
	_player.z_index = FRONT_Z if front else 0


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


## The Watchman's patrol grumble, unless he's still keeping quiet after the skull was taken.  # filip
func _grumble(id: String) -> void:
	if Time.get_ticks_msec() >= _watchman_quiet_until:
		_dialogue.play(id)


## Walk speed (and the walk frames with it, so his feet don't slide) as a share of his normal pace.
func _doctor_pace(pace: float) -> void:
	_doctor.speed = _doctor_speed * pace
	_doctor.move_fps = _doctor_fps * pace
