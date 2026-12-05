class_name Dialogue
extends CanvasLayer
## Plays conversations from a JSON file, one at a time, as speech bubbles over the speaker
## (when the speaker is visible on screen) or as subtitles (off-screen voices, narration).
##
## Usage:
##   var d: Dialogue = preload("res://scenes/dialogue/dialogue.tscn").instantiate()
##   d.lines_file = "res://content/dialogue/act1.json"
##   add_child(d)
##   d.memory = my_checkpointed_dictionary        # optional, see `memory`
##   d.add_speaker("Doctor", $Doctor, Vector2(0, -900))   # 2D; a Node3D takes a Vector3 offset
##   d.play("overhear")
##
## Priorities (per conversation in the JSON, default "talk"):
##   bark  - ambient line. Only plays if nothing else is playing AND its speaker is on screen;
##           otherwise it is dropped (never queued).
##   talk  - conversation. Cuts a bark. If a talk/event is playing, it waits in the queue.
##   event - reaction to something that just happened. Cuts anything immediately. A cut talk
##           resumes afterwards from the line it was on.
## "once": true conversations play to the end only once; that is remembered in `memory`.
## A conversation can also stop others when it starts (so one character never jumps between topics):
##   "ends": [ids]   - those stop for good (a "once" one counts as heard and won't play again).
##   "pauses": [ids] - those wait, keeping their line, until the game calls resume(id).
## A line can carry a recorded voice (name under content/sfx/, played through AudioManager);
## the line then stays up at least as long as the recording, and the voice stops when the line is cut.
## "advance": "key" - lines wait for `continue_action` (E) instead of a timer.
## Pressing `continue_action` on any other line skips to the next one (`skip_hint` says so).
## Text is BBCode ([i], [b], [color=#ff8080]...); a "_speakers" block styles each speaker.
## See scripts/dialogue/README.md for the JSON format.

## Emitted when a line appears.
signal line_started(id: String, index: int, who: String, text: String)
## Emitted when a conversation has played its last line.
signal finished(id: String)
## Emitted when a conversation is cut off (by an event or stop()).
signal interrupted(id: String)

enum Priority { BARK, TALK, EVENT }

const MEMORY_PREFIX := "dialogue:"
const RESUME_KEY := "dialogue_resume"

## JSON file with the conversations. Loaded in _ready (or call load_file()).
@export_file("*.json") var lines_file := ""
## Line time = max(min_line_time, base_line_time + seconds_per_char * characters).
@export var base_line_time := 0.9
@export var seconds_per_char := 0.055
@export var min_line_time := 1.6
## Pause between two conversations.
@export var gap := 0.3
## Screen margin (px) a speaker must be inside of to get a bubble instead of a subtitle.
@export var on_screen_margin := 40.0
## Bubbles wider than this (px) wrap onto more lines.
@export var max_bubble_width := 560.0
## Volume (dB) of recorded voice lines.
@export var voice_db := 0.0
## Extra seconds a voiced line stays up after its recording ends.
@export var voice_tail := 0.3
## Input action that shows the next line of an "advance": "key" conversation.
@export var continue_action := "interact"
## BBCode appended to a line that waits for `continue_action`.
@export var continue_hint := "  [color=#ffffff88][font_size=22](E)[/font_size][/color]"
## BBCode added under a timed line: pressing `continue_action` skips to the next line.
## Empty = no note (the skip still works).
@export var skip_hint := "\n[color=#ffffff66][font_size=16](E) skip[/font_size][/color]"

## Where "once" conversations are remembered ("dialogue:<id>" = true) and where an unfinished
## "once" talk stores its resume point ("dialogue_resume" = "<id>:<line>"). Point it at your
## checkpointed save dictionary so dialogue rolls back together with the checkpoint.
## Setting it resumes a talk that was cut off by a reload.
var memory: Dictionary = {}:
	set(value):
		memory = value
		_resume_from_memory.call_deferred()

var _data := {}            # id -> {priority, once, ends, pauses, wait_key, lines: [[who, text, seconds, voice]]}
var _styles := {}          # who -> {color, size} from the JSON's "_speakers"
var _speakers := {}        # who -> [[Node2D, offset], ...]
var _current := {}         # {id, index, priority, once}
var _queue: Array = []     # [{id, index}]
var _paused := {}          # id -> line index, held by "pauses" until resume(id)
var _line_time := 0.0
var _gap_time := 0.0
var _voice: AudioStreamPlayer
var _voice_stream: AudioStream

@onready var _bubble: RichTextLabel = %Bubble
@onready var _subtitle: RichTextLabel = %Subtitle


func _ready() -> void:
	_bubble.hide()
	_subtitle.hide()
	if not lines_file.is_empty():
		load_file(lines_file)


## Loads (replaces) all conversations from a JSON file.
func load_file(path: String) -> void:
	# Loaded as a JSON resource (not FileAccess) so it's included in exported builds.
	var res := load(path) as JSON
	var parsed: Variant = res.data if res else null
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Dialogue: can't parse %s" % path)
		return
	_data.clear()
	_styles = parsed.get("_speakers", {})
	for id: String in parsed:
		if id.begins_with("_"):
			continue # "_comment" etc.
		var conv: Dictionary = parsed[id]
		var lines: Array = []
		for raw in conv.get("lines", []):
			var line: Array = raw
			# Optional extras after [who, text]: a number = seconds on screen, a string = voice name.
			var seconds := -1.0
			var voice := ""
			for extra: Variant in line.slice(2):
				if extra is String:
					voice = extra
				else:
					seconds = float(extra)
			lines.append([str(line[0]), str(line[1]), seconds, voice])
		_data[id] = {
			"priority": Priority.get(str(conv.get("priority", "talk")).to_upper(), Priority.TALK),
			"once": bool(conv.get("once", false)),
			"ends": PackedStringArray(conv.get("ends", [])),
			"pauses": PackedStringArray(conv.get("pauses", [])),
			"wait_key": str(conv.get("advance", "time")) == "key",
			"lines": lines,
		}


## Bubbles for `who` appear over `node`:
##   Node2D: at node + offset (Vector2, node-local units).
##   Node3D: at node.global_position + offset (Vector3, world units), seen by the current Camera3D.
## Add several nodes for one speaker (e.g. the same character in two places): the first visible,
## on-screen one is used. Speakers without a node always get subtitles.
func add_speaker(who: String, node: Node, offset: Variant = null) -> void:
	if offset == null:
		offset = Vector3.ZERO if node is Node3D else Vector2.ZERO
	if not _speakers.has(who):
		_speakers[who] = []
	_speakers[who].append([node, offset])


## Plays a conversation by id. Returns false if it was dropped (unknown id, already heard,
## already playing/queued/paused, or a bark that can't play right now).
func play(id: String) -> bool:
	if not _data.has(id):
		push_warning("Dialogue: unknown conversation '%s'" % id)
		return false
	var conv: Dictionary = _data[id]
	if conv["once"] and has_heard(id):
		return false
	if _current.get("id", "") == id or _paused.has(id) 			or _queue.any(func(q: Dictionary) -> bool: return q["id"] == id):
		return false
	var priority: int = conv["priority"]
	var busy := not _current.is_empty()
	match priority:
		Priority.BARK:
			if busy or _anchor(conv["lines"][0][0]).is_empty():
				return false
			_start(id, 0)
		Priority.TALK:
			if busy and _current["priority"] != Priority.BARK:
				_queue.append({"id": id, "index": 0})
			else:
				_cut_current()
				_start(id, 0)
		Priority.EVENT:
			_cut_current()
			_start(id, 0)
	return true


## Cuts everything (current line and queue). Use it on scene/area changes.
func stop() -> void:
	if not _current.is_empty():
		interrupted.emit(_current["id"])
	_current = {}
	_stop_voice()
	_queue.clear()
	_paused.clear()
	memory.erase(RESUME_KEY)
	_bubble.hide()
	_subtitle.hide()


## Continues a conversation held by another one's "pauses", from the line it was on.
## It plays after whatever is playing or queued now. Does nothing if `id` isn't paused.
func resume(id: String) -> void:
	if _paused.has(id):
		_queue.append({"id": id, "index": _paused[id]})
		_paused.erase(id)


func has_heard(id: String) -> bool:
	return memory.get(MEMORY_PREFIX + id, false)


## True if play(id) could start or queue it: the id exists and it isn't a "once" already heard.
func can_play(id: String) -> bool:
	return _data.has(id) and not (_data[id]["once"] and has_heard(id))


## True while the current line waits for `continue_action` ("advance": "key").
func is_waiting_for_key() -> bool:
	return not _current.is_empty() and is_inf(_line_time)


## True while `id` is playing, or anything is playing if `id` is empty.
func is_playing(id := "") -> bool:
	if id.is_empty():
		return not _current.is_empty()
	return _current.get("id", "") == id


# ---------------------------------------------------------------- internals

## `continue_action` shows the next line. A key-advanced line takes the press (so the level
## doesn't also act on it); a timed line is skipped and the press still reaches the level,
## so E next to a door both skips the chatter and opens the door.
func _unhandled_input(event: InputEvent) -> void:
	if _current.is_empty() or not InputMap.has_action(continue_action) \
			or not event.is_action_pressed(continue_action):
		return
	if is_waiting_for_key():
		get_viewport().set_input_as_handled()
	_advance()


func _process(delta: float) -> void:
	if _current.is_empty():
		_bubble.hide()
		_subtitle.hide()
		_stop_voice() # the line was cut (event, ends, pauses)
		if _gap_time > 0.0:
			_gap_time -= delta
		elif not _queue.is_empty():
			var next: Dictionary = _queue.pop_front()
			_start(next["id"], next["index"])
		return
	_line_time -= delta
	if _line_time <= 0.0:
		_advance()
	if not _current.is_empty():
		_update_display()


func _start(id: String, index: int) -> void:
	for other: String in _data[id]["ends"]:
		_end(other)
	for other: String in _data[id]["pauses"]:
		_pause(other)
	_current = {"id": id, "index": index, "priority": _data[id]["priority"], "once": _data[id]["once"]}
	_show_line()


func _show_line() -> void:
	var line: Array = _data[_current["id"]]["lines"][_current["index"]]
	var text: String = line[1]
	_line_time = line[2] if line[2] > 0.0 \
			else INF if _data[_current["id"]].get("wait_key", false) \
			else maxf(min_line_time, base_line_time + seconds_per_char * _plain(text).length())
	_stop_voice()
	if not str(line[3]).is_empty():
		_voice = AudioManager.play_sfx(line[3], voice_db, 0.0)
		if _voice:
			_voice_stream = _voice.stream
			_line_time = maxf(_line_time, _voice_stream.get_length() + voice_tail)
	if _current["once"] and _current["priority"] == Priority.TALK:
		memory[RESUME_KEY] = "%s:%d" % [_current["id"], _current["index"]]
	line_started.emit(_current["id"], _current["index"], line[0], text)
	_update_display()


func _advance() -> void:
	_current["index"] += 1
	if _current["index"] < _data[_current["id"]]["lines"].size():
		_show_line()
		return
	var id: String = _current["id"]
	if _current["once"]:
		memory[MEMORY_PREFIX + id] = true
	if str(memory.get(RESUME_KEY, "")).begins_with(id + ":"):
		memory.erase(RESUME_KEY)
	_current = {}
	_gap_time = gap
	finished.emit(id)


## Cuts the current conversation. A cut talk goes back to the front of the queue to resume
## from its current line; barks and events are just dropped.
func _cut_current() -> void:
	if _current.is_empty():
		return
	if _current["priority"] == Priority.TALK:
		_queue.push_front({"id": _current["id"], "index": _current["index"]})
	interrupted.emit(_current["id"])
	_current = {}


## Stops `id` for good (playing, queued or paused). A "once" conversation counts as heard.
func _end(id: String) -> void:
	_paused.erase(id)
	_queue = _queue.filter(func(q: Dictionary) -> bool: return q["id"] != id)
	if _current.get("id", "") == id:
		interrupted.emit(id)
		_current = {}
	if _data.has(id) and _data[id]["once"]:
		memory[MEMORY_PREFIX + id] = true
	if str(memory.get(RESUME_KEY, "")).begins_with(id + ":"):
		memory.erase(RESUME_KEY)


## Holds `id` (playing or queued) at its current line until resume(id).
func _pause(id: String) -> void:
	if _current.get("id", "") == id:
		_paused[id] = _current["index"]
		interrupted.emit(id)
		_current = {}
		return
	for i in _queue.size():
		if _queue[i]["id"] == id:
			_paused[id] = _queue[i]["index"]
			_queue.remove_at(i)
			return


## Stops the current voice recording, unless its pooled player was already reused.
func _stop_voice() -> void:
	if is_instance_valid(_voice) and _voice.playing and _voice.stream == _voice_stream:
		_voice.stop()
	_voice = null
	_voice_stream = null


func _resume_from_memory() -> void:
	var entry := str(memory.get(RESUME_KEY, ""))
	var cut := entry.rfind(":")
	if cut <= 0:
		return
	var id := entry.left(cut)
	var index := int(entry.substr(cut + 1))
	if not _data.has(id) or has_heard(id) or is_playing(id) or _paused.has(id):
		return
	index = clampi(index, 0, _data[id]["lines"].size() - 1)
	if _current.is_empty():
		_start(id, index)
	else:
		_queue.push_front({"id": id, "index": index})


## Screen position for a bubble of `who`, or {} if the speaker isn't visible on screen.
func _anchor(who: String) -> Dictionary:
	var screen := get_viewport().get_visible_rect().grow(-on_screen_margin)
	for entry in _speakers.get(who, []):
		var node: Node = entry[0]
		if not is_instance_valid(node):
			continue
		var p := Vector2.INF
		if node is Node2D and (node as Node2D).is_visible_in_tree():
			p = (node as Node2D).get_global_transform_with_canvas() * (entry[1] as Vector2)
		elif node is Node3D and (node as Node3D).is_visible_in_tree():
			var cam := get_viewport().get_camera_3d()
			var world: Vector3 = (node as Node3D).global_position + (entry[1] as Vector3)
			if cam and not cam.is_position_behind(world):
				p = cam.unproject_position(world)
		if p != Vector2.INF and screen.has_point(p):
			return {"pos": p}
	return {}


func _update_display() -> void:
	var line: Array = _data[_current["id"]]["lines"][_current["index"]]
	var who: String = line[0]
	var text: String = line[1]
	var hint := continue_hint if is_waiting_for_key() else skip_hint
	var anchor := _anchor(who) if not who.is_empty() else {}
	if anchor.is_empty():
		_bubble.hide()
		var sub := _styled(who, text if who.is_empty() else "%s: %s" % [who, text]) + hint
		if _subtitle.text != sub:
			_subtitle.text = sub
		_subtitle.show()
		return
	_subtitle.hide()
	var bubble := _styled(who, text) + hint
	if _bubble.text != bubble:
		_set_bubble_text(bubble)
	var screen := get_viewport().get_visible_rect()
	var pos: Vector2 = anchor["pos"] - Vector2(_bubble.size.x * 0.5, _bubble.size.y)
	pos.x = clampf(pos.x, 8.0, screen.size.x - _bubble.size.x - 8.0)
	pos.y = maxf(pos.y, 8.0)
	_bubble.position = pos
	_bubble.show()


## Wraps `text` in the speaker's "_speakers" style: "color" (e.g. "#ffb0c0") and "size" (font px).
func _styled(who: String, text: String) -> String:
	var style: Dictionary = _styles.get(who, {})
	if style.has("size"):
		text = "[font_size=%d]%s[/font_size]" % [int(style["size"]), text]
	if style.has("color"):
		text = "[color=%s]%s[/color]" % [str(style["color"]), text]
	return text


## `text` without BBCode tags (for the reading-time estimate).
func _plain(text: String) -> String:
	var re := RegEx.create_from_string("\\[[^\\]]*\\]")
	return re.sub(text, "", true)


## One line as wide as its text, or wrapped at max_bubble_width.
func _set_bubble_text(text: String) -> void:
	_bubble.text = text
	_bubble.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bubble.custom_minimum_size = Vector2.ZERO
	_bubble.size = Vector2(max_bubble_width * 4.0, 0.0)
	var width := ceilf(_bubble.get_content_width())
	if width > max_bubble_width:
		_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		width = max_bubble_width
	_bubble.size = Vector2(width, 0.0)
	_bubble.size.y = ceilf(_bubble.get_content_height())
