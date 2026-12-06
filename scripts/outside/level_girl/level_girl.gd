extends OutsideLevel
## Act 4 "girl" level: hide and seek in the girl's house. Beats and layout: scripts/outside/level_girl/README.md.
## Built on OutsideLevel and the Street prefab. The house sits at x + HOUSE, the attic at x + ATTIC.
##
## Dad (hall + living room) and Mom (kitchen) walk back and forth and CHECK every hiding spot on
## their way, so you can't wait in one until they pass. Switch a room's lamp off (they go and relight
## it) or switch on the TV / kettle (they go and look) to slip past. In the attic the girl (waiting by the chest) joins you
## and replays your moves a second behind you. Good deed: get her to home base (the front door) unseen.
## Or take her out of the window to the hatch. Coming in the front door with her = caught.

const LINES := "res://content/dialogue/act4.json"  ## all act 4 lines

const HOUSE := 3000.0 * S
const ATTIC := 5000.0 * S
const HATCH_X := 230.0 * S
const STREET_WINDOW_X := 530.0 * S
# house (x from the house's left wall)
const FRONT_DOOR_X := HOUSE + 25.0 * S
const HOME_BASE_X := HOUSE + 150.0 * S  ## the girl wins when she gets left of this
const LADDER_X := HOUSE + 1250.0 * S
# attic
const HATCH_DOWN_X := ATTIC + 60.0 * S
const CHEST_X := ATTIC + 340.0 * S
const WINDOW_X := ATTIC + 620.0 * S

const COUNT_TIME := 4.5  ## Dad counts this long at home base before he starts searching
const CHECK_TIME := 0.9  ## a searcher looks into a hiding spot this long
const TURN_TIME := 0.6  ## ...and waits this long at a route end without a spot
const RELIGHT_TIME := 0.8
const LOOK_AROUND := 1.5  ## after relighting a lamp: "who did that?"
const LOOK_TIME := 3.5  ## staring at the TV / kettle
const GIRL_DELAY := 1.0  ## the girl replays your moves this many seconds later

var _searchers: Array[Dictionary] = []
var _searching := false
var _counting := false  ## Dad is counting at home base: lures wait until he is done  # martin
var _girl_found := false  ## the last catch was the girl, not you
var _cheat := false  ## caught coming in the front door with her
var _trail: Array = []  # [time, x, crouching] of the player, for the girl's replay
var _time := 0.0
var _last_player_x := 0.0
var _girl_crouching := false

@onready var _street: Street = %Street
@onready var _doll: Sprite2D = %Doll  ## her doll in your hand once she gave it to you
@onready var _dad: Node2D = %Dad
@onready var _mom: Node2D = %Mom
@onready var _girl: Node2D = %Girl
@onready var _hall_lamp: Lamp = %HallLamp
@onready var _living_lamp: Lamp = %LivingLamp
@onready var _kitchen_lamp: Lamp = %KitchenLamp
@onready var _tv_screen: CanvasItem = %TVScreen
@onready var _steam: CanvasItem = %Steam


func _ready() -> void:
	lines_file = LINES
	npcs = [_dad, _mom]
	covers = [%Coats, %Sofa, %Armchair, %Table]
	super()


func _build_level() -> void:
	_street.trap_bush.visible = false  # act 3's park overlaps the house interior
	_dialogue.add_speaker("Girl", _girl, Vector2(0.0, -_girl.body_height * 1.2))
	_build_searchers()
	# street
	add_trigger(HATCH_X + 40.0 * S, HATCH_X + 120.0 * S, _dialogue.play.bind("street_intro"))
	add_interact(HATCH_X, "Give the bogeyman what you carry", _deliver, _carrying_something)
	add_interact(_street.girl_door_x(), "Go in the front door", _enter_front_door)  # martin: follows the house drawing
	(_spawns.get_node("porch") as Node2D).global_position.x = _street.girl_door_x()  # martin: leaving by the door puts you there
	add_interact(STREET_WINDOW_X, "Climb in her window", _teleport.bind("attic_window", "objects/creak_01"), _has_flag.bind("window_open"))
	# house
	add_interact(FRONT_DOOR_X, "Leave by the front door", _teleport.bind("porch"), _may_leave_by_door)
	add_checkpoint("living")  # martin: halfway, in the dark doorway of the middle room
	add_checkpoint("nook")
	add_interact(LADDER_X, "Climb up to the attic", _teleport.bind("attic", "objects/creak_02"))
	# attic
	add_interact(HATCH_DOWN_X, "Climb down the ladder", _attic_exit.bind(_teleport.bind("nook", "objects/creak_02")))
	add_interact(CHEST_X, "Whisper: \"I can help you win\"", _find_girl, _not_flag.bind("girl_found"))
	add_interact(WINDOW_X, "Climb out of the window", _attic_exit.bind(_leave_by_window))
	if State.flag("won"):
		_girl.global_position.x = HOME_BASE_X - 60.0 * S


## Every spawn: the girl comes with you; spawning in the hall (a new round) makes Dad count again.
func _spawn_at(id: String) -> void:
	super(id)
	_reset_trail()
	_start_round(id == "hall" and not _girl_following() and not State.flag("won"))


# ---------------------------------------------------------------- searchers

func _build_searchers() -> void:
	_searchers = [
		{"npc": _dad, "lamps": [_hall_lamp, _living_lamp], "lamp_line": "dad_lamp",
				"route": [110.0, 335.0, 605.0, 780.0], "spots": {1: %Coats, 2: %Sofa, 3: %Armchair},
				"thing": %TVTarget, "thing_x": HOUSE + 520.0 * S, "thing_on": false, "thing_line": "dad_tv",
				"check_lines": ["dad_check_1", "dad_check_2", "dad_check_3"]},
		{"npc": _mom, "lamps": [_kitchen_lamp], "lamp_line": "mom_lamp",
				"route": [930.0, 1005.0, 1150.0], "spots": {1: %Table},
				"thing": %KettleTarget, "thing_x": HOUSE + 930.0 * S, "thing_on": false, "thing_line": "mom_kettle",
				"check_lines": ["mom_check_1", "mom_check_2"]},
	]
	for s in _searchers:
		s["route"] = (s["route"] as Array).map(func(x: float) -> float: return HOUSE + x * S)
		s["view"] = (s["npc"] as Node2D).view_range
		for lamp: Lamp in s["lamps"]:
			lamp.toggled.connect(_on_lamp.bind(s, lamp))
		(s["thing"] as TentacleTarget).activated.connect(_on_thing.bind(s))


func _start_round(counting: bool) -> void:
	_searching = not State.flag("won")
	_counting = false
	for s in _searchers:
		var npc: Node2D = s["npc"]
		s["idx"] = 1
		s["dir"] = 1
		s["thing_on"] = false
		npc.global_position.x = s["route"][0]
		npc.facing = 1
		npc.view_range = s["view"]
	_tv_screen.visible = false
	_steam.visible = false
	if not _searching:
		_celebrate()
		return
	_resume(_searchers[1])
	if counting:
		_counting = true
		_dad.facing = -1  # eyes covered, facing the door
		_dad.view_range = 0.0
		_dialogue.play("count")
		_dad.run([{"wait": COUNT_TIME}, {"call": _end_count}])
	else:
		_resume(_searchers[0])


func _end_count() -> void:
	_counting = false
	_dad.view_range = _searchers[0]["view"]
	_dialogue.play("home_base_rule")
	_resume(_searchers[0])


## Next thing to do: relight a dark lamp, look at the TV / kettle, or walk on along the route.
func _resume(s: Dictionary) -> void:
	if not _searching:
		return
	var npc: Node2D = s["npc"]
	for lamp: Lamp in s["lamps"]:
		if not lamp.enabled:
			_relight(s, lamp)
			return
	if s["thing_on"]:
		var x: float = s["thing_x"]
		var side := signf(npc.global_position.x - x) if absf(npc.global_position.x - x) > 1.0 else 1.0
		npc.run([{"walk": x + side * 30.0 * S}, {"face": -int(side)}, {"wait": LOOK_TIME},
				{"call": _thing_off.bind(s)}, {"wait": 0.4}, {"call": _resume.bind(s)}])
		return
	# Interrupted on the way: he walks on to the same waypoint. Once there (and the spot checked),
	# the route moves on, so a lure never sends him back to a spot he has just checked.
	var steps: Array = [{"walk": s["route"][s["idx"]]}]
	if (s["spots"] as Dictionary).has(s["idx"]):
		steps += [{"wait": 0.3}, {"call": _check_spot.bind(s, s["spots"][s["idx"]])}, {"wait": CHECK_TIME}]
	else:
		steps += [{"call": _advance.bind(s)}, {"wait": TURN_TIME}]
	steps.append({"call": _resume.bind(s)})
	npc.run(steps)


func _advance(s: Dictionary) -> void:
	var n: int = (s["route"] as Array).size()
	if s["idx"] + s["dir"] < 0 or s["idx"] + s["dir"] >= n:
		s["dir"] = -s["dir"]
	s["idx"] += s["dir"]


func _relight(s: Dictionary, lamp: Lamp) -> void:
	(s["npc"] as Node2D).run([{"walk": lamp.global_position.x}, {"wait": RELIGHT_TIME},
			{"call": _relit.bind(lamp)}, {"wait": LOOK_AROUND}, {"call": _resume.bind(s)}])


func _relit(lamp: Lamp) -> void:
	lamp.set_on(true)
	AudioManager.play_sfx("objects/lamp_switch_02", -4.0)


func _on_lamp(on: bool, s: Dictionary, lamp: Lamp) -> void:
	if on or not _searching:
		return
	if _counting and s["npc"] == _dad:
		return  # martin: don't cut his count short (he'd stay blind); _end_count -> _resume relights it
	_dialogue.play(s["lamp_line"])
	_relight(s, lamp)


func _on_thing(s: Dictionary) -> void:
	if s["thing_on"] or not _searching:
		return
	s["thing_on"] = true
	if s["npc"] == _dad:
		_tv_screen.visible = true
		AudioManager.play_sfx("objects/lamp_switch_01")  # TODO: TV noise
	else:
		_steam.visible = true
		AudioManager.play_sfx("objects/creak_03", -6.0)  # TODO: kettle whistle
	if _counting and s["npc"] == _dad:
		return  # martin: he notices it once he's done counting (_end_count -> _resume)
	_dialogue.play(s["thing_line"])
	_resume(s)  # relighting a dark lamp comes first (see _resume)


func _thing_off(s: Dictionary) -> void:
	s["thing_on"] = false
	if s["npc"] == _dad:
		_tv_screen.visible = false
	else:
		_steam.visible = false


## A searcher looks into a hiding spot: whoever crouches in it is found.
func _check_spot(s: Dictionary, spot: Control) -> void:
	_advance(s)
	if randf() < 0.35:
		var lines: Array = s["check_lines"]
		_dialogue.play(lines.pick_random())
	var r := spot.get_global_rect()
	if r.has_point(player_point()):  # filip: crouched, or standing behind the tall wardrobe
		_caught(s["npc"])
	elif _girl_following() and _girl_crouching and r.has_point(_girl_point()):
		_found_girl(s["npc"])
	elif not State.flag("hint_spots") and _player.global_position.x >= HOUSE and _player.global_position.x < ATTIC:
		State.set_flag("hint_spots")
		_dialogue.play("hint_spots")


# ---------------------------------------------------------------- the girl

func _find_girl() -> void:
	State.set_flag("girl_found")
	_reset_trail()
	AudioManager.play_sfx("objects/creak_01", -4.0)
	_dialogue.play("girl_found")
	State.save_checkpoint("attic")


func _girl_following() -> bool:
	return State.flag("girl_found") and not State.flag("won")


func _girl_point() -> Vector2:
	return Vector2(_girl.global_position.x, CROUCH_POINT if _girl_crouching else STAND_POINT)


func _reset_trail() -> void:
	_trail.clear()
	_time = 0.0
	_last_player_x = _player.global_position.x
	if _girl_following():
		_girl.global_position.x = _player.global_position.x
		_set_girl_crouch(_player.is_crouching)


## She replays where you were (and whether you crouched) GIRL_DELAY seconds ago.
func _update_girl(delta: float) -> void:
	if absf(_player.global_position.x - _last_player_x) > 300.0 * S:  # went through a door
		_reset_trail()
	_last_player_x = _player.global_position.x
	_time += delta
	_trail.append([_time, _player.global_position.x, _player.is_crouching])
	while _trail.size() > 1 and _trail[1][0] <= _time - GIRL_DELAY:
		_trail.pop_front()
	var sample: Array = _trail[0]
	if sample[0] > _time - GIRL_DELAY and _trail.size() > 1:
		return  # not a second of history yet: she waits
	var dx: float = sample[1] - _girl.global_position.x
	if absf(dx) > 1.0:
		_girl.facing = 1 if dx > 0.0 else -1
	_girl.global_position.x = sample[1]
	_set_girl_crouch(sample[2])


func _set_girl_crouch(crouching: bool) -> void:
	_girl_crouching = crouching
	_girl.scale.y = 0.65 if crouching else 1.0


func _found_girl(npc: Node2D) -> void:
	_girl_found = true
	_caught(npc)


# ---------------------------------------------------------------- doors, window, win

func _may_leave_by_door() -> bool:
	return not _girl_following()


## The attic's ladder and window stay shut until you've spoken with her.
func _attic_exit(action: Callable) -> void:
	if not State.flag("girl_found"):
		_dialogue.play("talk_first")
		return
	action.call()


func _leave_by_window() -> void:
	State.set_flag("window_open")
	_teleport("window_out", "objects/window_latch")


## From the street with her: Dad is right behind the door.
func _enter_front_door() -> void:
	if not _girl_following():
		_teleport("hall")
		return
	_cheat = true
	_freeze()
	AudioManager.play_sfx("objects/door_open")
	_player.global_position.x = FRONT_DOOR_X + 10.0 * S
	_reset_trail()
	_dad.run([])
	_dad.global_position.x = FRONT_DOOR_X + 90.0 * S
	_dad.facing = -1
	_caught(_dad)


func _celebrate() -> void:
	_searching = false
	_tv_screen.visible = false
	_steam.visible = false
	for s in _searchers:
		var npc: Node2D = s["npc"]
		npc.view_range = 0.0
	_dad.run([{"walk": HOME_BASE_X + 90.0 * S}, {"face": -1}])
	_mom.run([{"walk": HOME_BASE_X + 160.0 * S}, {"face": -1}])
	_girl.active = true
	_girl.facing = 1


func _win() -> void:
	State.set_flag("won")
	State.set_flag("has_doll")
	_set_girl_crouch(false)
	AudioManager.play_sfx("ui/checkpoint")
	_dialogue.play("girl_wins")
	_celebrate()


func _deliver() -> void:
	var fake := State.flag("has_doll")
	var text := "You give the bogeyman the %s.\n\"…A LITTLE SISTER. GOOD.\"\n\n" % ("DOLL" if fake else "GIRL")
	if fake:
		text += "It couldn't tell the difference.\nGood deed done (fakes: 1 / 1)."
	else:
		text += "Her parents are still searching the house.\n(fakes: 0 / 1)"
	if not fake:
		_girl.active = false
	Story.deliver(4, not fake)  # martin: remember real/fake for the basement
	_end(text)


func _carrying_something() -> bool:
	return State.flag("has_doll") or (_girl_following() and _player.global_position.x < HOUSE)


# ---------------------------------------------------------------- loop and OutsideLevel overrides

func _process(delta: float) -> void:
	super(delta)
	_doll.visible = State.flag("has_doll")
	if _doll.visible:
		_doll.position = Vector2(170.0 * _player.facing, -330.0 if _player.is_crouching else -520.0) * _player.size  # martin: size
		_doll.flip_h = _player.facing < 0
	if _frozen or not _girl_following():
		return
	_update_girl(delta)
	if _girl.global_position.x <= HOME_BASE_X and _girl.global_position.x >= HOUSE:
		_win()
		return
	var p := _girl_point()
	if is_point_lit(p):
		for npc in npcs:
			if npc_sees(npc, p):
				_found_girl(npc)
				return


func _is_indoors(x: float) -> bool:
	return x >= HOUSE - 200.0 * S


## The parents only see within the room they stand in (hall, middle room, kitchen: the house
## lamps' rooms), not across the walls between them. Used for you and for the girl.  # martin
func npc_sees(npc: Node2D, p: Vector2) -> bool:
	return super(npc, p) and _room_at(npc.global_position.x) == _room_at(p.x)


## Which house room x is in: 0 hall, 1 middle room, 2 kitchen, -1 elsewhere.  # martin
func _room_at(x: float) -> int:
	var lamps: Array[Lamp] = [_hall_lamp, _living_lamp, _kitchen_lamp]
	for i in lamps.size():
		var r: Vector2 = lamps[i].get_meta("room", Vector2.ZERO)
		if x >= r.x and x <= r.y:
			return i
	return -1


func _carried_item() -> String:
	if State.flag("has_doll"):
		return "her doll"
	if _girl_following():
		return "the girl (following you)"
	return "nothing"


func _caught_line(npc: Node2D) -> String:
	if _cheat:
		return "caught_front_door"
	if _girl_found:
		return "girl_found_" + str(npc.npc_name).to_snake_case()
	return super(npc)
