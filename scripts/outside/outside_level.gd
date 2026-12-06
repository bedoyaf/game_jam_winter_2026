class_name OutsideLevel
extends Node2D
## Base for the outside act levels (level_book, level_bones…): the stealth rules every act shares.
## See scripts/outside/README.md.
##
## CAUGHT = the player is lit AND an NPC sees them. Lit = inside an enabled light's range, inside
## its room (metadata "room"), and not crouched in cover (unless the light has "ignores_cover").
## Lights with metadata "harmless" (a candle in your hand) only look lit; they never make you lit.
## Positions are prototype px × S (S = player sprite height / prototype player height).
##
## A level extends this: in its _ready() it sets `lines_file`, `npcs` and `covers`, then calls
## super(); it builds its beats in _build_level() with add_trigger / add_interact / add_checkpoint.
## The scene needs %Player (with a Camera2D), %Tentacle, %Snow, %Debug and %Spawns (one Marker2D
## per spawn id, "start" included).

const State := preload("res://scripts/outside/level_book/level_book_state.gd")
## Whole-game story (martin): acts call Story.deliver(act, real) before _end(); see scripts/story/README.md.
const Story := preload("res://scripts/story/story_state.gd")
const DialogueScene := preload("res://scenes/dialogue/dialogue.tscn")

const S := 990.0 / 56.0
const NO_ROOM := Vector2(-1e7, 1e7)

const STAND_POINT := -48.0 * S   ## point tested for light, from the floor
const CROUCH_POINT := -24.0 * S
const INTERACT_RANGE := 45.0 * S
const TENTACLE_Y := -40.0 * S
const TENTACLE_CROUCH_Y := -24.0 * S
const TENTACLE_COVER_Z := 1  ## behind cover the tentacle draws under it (covers are z 2), like the player
## Loudness of the scare sting when you are caught (dB; 0 = as recorded, +6 = about twice as loud).
const CAUGHT_STING_DB := 10.0
const HATCH_PEEK_RANGE := 2600.0  ## the hatch lid lifts a little when you come this close (world units)
const HATCH_OPEN_RANGE := 1100.0  ## ...and opens wide when you bring something this close

## Draws NPC sight lines and the player's lit/hidden box, and shows lit/dark + checkpoint in the HUD.
## Off for playing; set it to true here while tuning a level.
static var show_debug := false

var is_lit := false
## The act's dialogue lines (scripts/dialogue/README.md). Set before super._ready().
var lines_file := ""
## NPCs that can catch the player; they also speak through the dialogue. Set before super._ready().
var npcs: Array[Node2D] = []
## Rects the player hides in while crouched. Set before super._ready().
var covers: Array[Control] = []

var _triggers: Array = []   # {x0, x1, action, condition, fired}
var _interacts: Array = []  # {x, prompt, action, enabled}
var _frozen := false
var _ended := false
var _dialogue: Dialogue
var _flash_time := 0.0
var _tentacle_z := 0  # its z_index from the scene (unlit, above the lighting), restored out of cover
var _hud: Label
var _prompt_label: Label
var _big_label: Label
var _fade: ColorRect

@onready var _player: CharacterBody2D = %Player
@onready var _camera: Camera2D = %Player.get_node("Camera2D")
@onready var _tentacle: Node2D = %Tentacle
@onready var _snow: Snow = %Snow
@onready var _debug: Node2D = %Debug
@onready var _spawns: Node2D = %Spawns
@onready var _street_node: Node = get_node_or_null("%Street")  ## the shared street (hatch art), if the level has one


func _ready() -> void:
	if State.level != scene_file_path:  # a fresh start of this act, not a reload after being caught
		State.reset()
		State.level = scene_file_path
	AudioManager.play_music("background_music")  # ambient for every 2D act; keeps playing across reloads
	_tentacle_z = _tentacle.z_index
	_build_ui()
	_debug.draw.connect(_draw_debug)
	_build_dialogue()
	_build_level()
	_build_dialogue_triggers()
	_spawn_at(State.spawn if _spawns.has_node(State.spawn) else "start")


## Override: the act's beats (triggers, interacts, checkpoints, NPC routines, extra speakers).
func _build_level() -> void:
	pass


## Override: hints shown while playing (called every frame).
func _check_hints() -> void:
	pass


## Override: what the HUD says the player carries.
func _carried_item() -> String:
	return "nothing"


## Override: no snow and wooden footsteps at this x (house interiors).
func _is_indoors(_x: float) -> bool:
	return false


## Override: called when the player goes through a door, before the fade.
func _before_teleport(_id: String) -> void:
	pass


## Override: the dialogue id played when `npc` catches the player.
func _caught_line(npc: Node2D) -> String:
	return "caught_" + str(npc.npc_name).to_snake_case()


## Dialogue prefab (scripts/dialogue/README.md). Its memory is State.flags, so heard lines roll
## back with checkpoints. NPC "say" steps pass dialogue ids.
func _build_dialogue() -> void:
	_dialogue = DialogueScene.instantiate()
	_dialogue.lines_file = lines_file
	add_child(_dialogue)
	_dialogue.memory = State.flags
	for npc in npcs:
		_dialogue.add_speaker(npc.npc_name, npc, Vector2(0.0, -npc.body_height * 1.1))
		npc.said.connect(func(_who: String, id: String) -> void: _dialogue.play(id))


## Wires every DialogueTrigger under this level (scripts/dialogue_trigger/README.md).
func _build_dialogue_triggers() -> void:
	for node in get_tree().get_nodes_in_group(DialogueTrigger.GROUP):
		var t := node as DialogueTrigger
		if t == null or not is_ancestor_of(t) or t.dialogue_id.is_empty():
			continue
		if t.speaker and not t.speaker_name.is_empty():
			_dialogue.add_speaker(t.speaker_name, t.speaker, Vector2(0.0, -t.bubble_height))
		var x := t.global_position.x
		var play := _dialogue.play.bind(t.dialogue_id)
		if t.mode == DialogueTrigger.Mode.WALK_IN:
			add_trigger(x - t.half_width, x + t.half_width, play, _trigger_allowed.bind(t))
		else:
			add_interact(x, t.prompt, play, _trigger_allowed.bind(t, true))
		if not t.sets_flag.is_empty():
			_dialogue.finished.connect(func(id: String) -> void:
				if id == t.dialogue_id:
					State.set_flag(t.sets_flag))


func _trigger_allowed(t: DialogueTrigger, interact := false) -> bool:
	if not t.requires_flag.is_empty() and not State.flag(t.requires_flag):
		return false
	if not t.blocked_by_flag.is_empty() and State.flag(t.blocked_by_flag):
		return false
	if interact:  # no prompt while it's playing or once it can't play again
		return _dialogue.can_play(t.dialogue_id) and not _dialogue.is_playing(t.dialogue_id)
	return true


# ---------------------------------------------------------------- conditions

func _not_flag(flag_name: String) -> bool:
	return not State.flag(flag_name)


func _has_flag(flag_name: String) -> bool:
	return State.flag(flag_name)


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


func _spawn_at(id: String) -> void:
	State.save_checkpoint(id)
	_player.global_position = (_spawns.get_node(id) as Node2D).global_position
	_player.velocity = Vector2.ZERO
	_snow.enabled = not _is_indoors(_player.global_position.x)
	get_tree().call_group("outdoor_foreground", "set_visible", _snow.enabled)  # jakub: no street bushes indoors
	_player.footstep_surface = "snow" if _snow.enabled else "wood"
	_camera.reset_smoothing()


## Walk through a door: fade, move to the spawn there (it becomes the checkpoint), fade in.
func _teleport(id: String, sound := "objects/door_open") -> void:
	_freeze()
	_dialogue.stop()  # don't carry talk through the door
	_before_teleport(id)
	AudioManager.play_sfx(sound)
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


## End of the act: freeze and go straight down to Martin's basement. `_text` (what was handed
## over) is no longer shown.  # jakub: no end screen
func _end(_text: String) -> void:
	_freeze()
	_ended = true
	State.reset()
	Story.go_to_basement()


# ---------------------------------------------------------------- light & detection

func player_point() -> Vector2:
	return Vector2(_player.global_position.x, (CROUCH_POINT if _player.is_crouching else STAND_POINT) * _player.size)  # martin: size


func in_cover(p: Vector2) -> bool:
	for c in covers:
		if c.get_global_rect().has_point(p):
			return true
	return false


func is_point_lit(p: Vector2) -> bool:
	for node in get_tree().get_nodes_in_group("light"):
		var l := node as LightSource
		if l == null or not l.enabled or not l.is_visible_in_tree() or l.get_meta("harmless", false):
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


## Right next to an NPC with a `touch_range` and not in cover: caught, even in the dark.  # jakub
func npc_touches(npc: Node2D, p: Vector2) -> bool:
	var reach: float = npc.get("touch_range") if "touch_range" in npc else 0.0
	if reach <= 0.0 or not npc.active or in_cover(p):
		return false
	if p.x < npc.room.x or p.x > npc.room.y:
		return false
	return absf(p.x - npc.global_position.x) <= reach


# ---------------------------------------------------------------- radio  # jakub

const RADIO_MUSIC := preload("res://content/music/radio_music.wav")
var _radio_music: AudioStreamPlayer2D


## A radio switched on: radio_music.wav loops from `at` (heard across the room) until
## stop_radio_music(). On the Music bus, so the music volume slider covers it.
func play_radio_music(at: Vector2) -> void:
	stop_radio_music(0.0)
	var song := RADIO_MUSIC.duplicate() as AudioStreamWAV
	song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	song.loop_end = int(song.get_length() * song.mix_rate)
	_radio_music = AudioStreamPlayer2D.new()
	_radio_music.stream = song
	_radio_music.bus = "Music"
	_radio_music.max_distance = 12000.0
	add_child(_radio_music)
	_radio_music.global_position = at
	_radio_music.play()


## Someone switches the radio off: the music fades out over `fade` seconds.
func stop_radio_music(fade := 0.4) -> void:
	if _radio_music == null:
		return
	var p := _radio_music
	_radio_music = null
	if fade <= 0.0:
		p.queue_free()
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -60.0, fade)
	tw.tween_callback(p.queue_free)


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	_flash_time -= delta
	_tentacle.enabled = not _frozen and absf(_player.velocity.x) < 1.0  # stand still to use it; walking pulls it back
	if not _frozen:
		_tentacle.position.y = (TENTACLE_CROUCH_Y if _player.is_crouching else TENTACLE_Y) * _player.size  # martin: size
		_check_triggers()
		_check_hints()
		var p := player_point()
		# Behind cover (standing or crouched): no shadow outline showing through it.
		var hidden := in_cover(Vector2(p.x, CROUCH_POINT * _player.size))  # martin: size
		_player.casts_shadow = not hidden
		_tentacle.z_index = TENTACLE_COVER_Z if hidden else _tentacle_z
		is_lit = is_point_lit(p)
		for npc in npcs:
			if (is_lit and npc_sees(npc, p)) or npc_touches(npc, p):  # jakub: touch_range
				_caught(npc)
				break
	_update_hatch()
	_update_hud()
	if show_debug:
		_debug.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if _ended:  # already on the way down to the basement (see _end)
		return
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
	AudioManager.play_sfx("stings/scare_01", CAUGHT_STING_DB, 0.0)  # filip: the scare sting when you are caught
	_dialogue.play(_caught_line(npc))
	_big_label.text = "CAUGHT"
	await get_tree().create_timer(1.4).timeout
	State.restore_checkpoint()
	SceneManager.reload_scene()


# ---------------------------------------------------------------- debug drawing (above the lighting)

func _draw_debug() -> void:
	if not show_debug:
		return
	for npc in npcs:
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
	var status := ""
	if show_debug:
		status = "%s · carrying: %s · checkpoint: %s" % ["LIT" if is_lit else "in the dark", _carried_item(), State.checkpoint]
	elif _carried_item() != "nothing":
		status = "carrying: %s" % _carried_item()
	if _flash_time > 0.0:
		status += "   ✓ CHECKPOINT"
	_hud.text = "A/D move · S crouch · E interact · Left click: tentacle\n" + status
	var it := {} if _frozen else _nearest_interact()
	_prompt_label.text = "" if it.is_empty() else "[E] " + str(it["prompt"])


## The hatch peeks open as you come near, and opens wide when you bring the bogeyman something.
func _update_hatch() -> void:
	if _street_node == null or not _street_node.has_method("set_hatch"):
		return
	var d := absf(_player.global_position.x - _street_node.hatch_x())
	var state := 0
	if d < HATCH_PEEK_RANGE:
		state = 1
		if d < HATCH_OPEN_RANGE and _carried_item() not in ["", "nothing"]:
			state = 2
	_street_node.set_hatch(state)
