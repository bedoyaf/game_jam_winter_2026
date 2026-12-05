extends Node2D
## Headless logic test for the Dialogue prefab. Run:
##   godot --headless --path . res://sandbox/jakub/dialogue_test/dialogue_selftest.tscn
## Prints PASS/FAIL per check and quits.

const DialogueScene := preload("res://scenes/dialogue/dialogue.tscn")
const ACT1_IDS := ["hint_crouch", "hint_tentacle", "girl_way_there", "window_buddy",
		"window_whistle", "porch_bulb", "overhear", "radio", "radio_off", "floor_lamp_fuses",
		"book_missed", "study_gone", "study_doubt", "study_stuffy", "window_open", "girl_awake",
		"flicker_1", "flicker_2", "flicker_3", "girl_sees_book", "girl_sees_you", "give_book",
		"caught_old_man", "caught_doctor"]

var _fails := 0
var _a: Node2D
var _b: Node2D
var _far: Node2D


func _ready() -> void:
	_a = _marker(Vector2(400, 600))
	_b = _marker(Vector2(1400, 600))
	_far = _marker(Vector2(-9000, 600))

	var d := _make({})
	_check("act1.json has every id level_book uses", _act1_ok())

	# barks
	_check("bark: speaker off screen -> dropped", not d.play("bark_far"))
	_check("bark: idle + on screen -> plays", d.play("bark") and d.is_playing("bark"))
	_check("talk cuts a bark", d.play("talk1") and d.is_playing("talk1"))
	_check("bark while talking -> dropped", not d.play("bark"))
	_check("same talk twice -> ignored", not d.play("talk1"))

	# queue + event cut + resume
	_check("talk while talking -> queued", d.play("talk2") and d.is_playing("talk1"))
	_tick(d, 3.0) # into line 2 of talk1
	_check("talk1 is on line 2", d._current["index"] == 1)
	_check("event cuts the talk", d.play("event") and d.is_playing("event"))
	_tick(d, 2.0) # event ends
	_tick(d, 0.5) # gap -> talk1 resumes
	_check("talk1 resumes at line 2 after the event", d.is_playing("talk1") and d._current["index"] == 1)
	_check("not heard before the end", not d.has_heard("talk1"))
	while d.is_playing("talk1"):
		_tick(d, 0.05)
	_check("once talk heard after its last line", d.has_heard("talk1") and d.memory.has("dialogue:talk1"))
	_check("resume key cleared when finished", not d.memory.has("dialogue_resume"))
	_tick(d, 0.4)
	_check("queued talk2 plays after talk1", d.is_playing("talk2"))
	_check("heard once-talk can't replay", not d.play("talk1"))

	# checkpoint resume: memory saved mid-conversation
	var mem := {}
	var d2 := _make(mem)
	d2.play("talk1")
	_tick(d2, 3.0)
	var saved := mem.duplicate() # what a checkpoint would store
	_check("checkpoint mid-talk stores the resume line", str(saved.get("dialogue_resume", "")) == "talk1:1")
	d2.stop()
	_check("stop() clears the queue and resume key", not d2.is_playing() and not mem.has("dialogue_resume"))
	var d3 := _make(saved) # the reload after getting caught
	await get_tree().process_frame
	_check("reload resumes the talk at the saved line", d3.is_playing("talk1") and d3._current["index"] == 1)

	# display
	var d4 := _make({})
	d4.play("talk1")
	d4._update_display()
	_check("on-screen speaker -> bubble", d4._bubble.visible and not d4._subtitle.visible)
	d4.play("narration")
	d4.stop()
	d4.play("narration")
	d4._update_display()
	_check("narration -> subtitle", d4._subtitle.visible and not d4._bubble.visible)
	d4.add_speaker("Far", _far)
	d4.stop()
	d4.play("long")
	d4._update_display()
	print("  bubble size: ", d4._bubble.size)
	_check("long bubble wraps to max width", d4._bubble.size.x <= d4.max_bubble_width + 1.0 and d4._bubble.size.y > 50.0)

	# "pauses": held at its line until resume(), after what is playing
	var d6 := _make({})
	d6.play("talk1")
	_tick(d6, 3.0) # line 2
	d6.play("pauser")
	_tick(d6, 3.0) # pauser over: talk1 must NOT come back by itself
	_check("paused talk doesn't resume by itself", not d6.is_playing("talk1"))
	_check("paused talk can't be restarted with play()", not d6.play("talk1"))
	d6.play("back")
	d6.resume("talk1")
	_check("resume waits for what is playing", d6.is_playing("back"))
	while d6.is_playing("back"):
		_tick(d6, 0.05)
	_tick(d6, 0.4)
	_check("resumed talk continues at its line", d6.is_playing("talk1") and d6._current["index"] == 1)

	# "ends": stopped for good, counts as heard
	var mem7 := {}
	var d7 := _make(mem7)
	d7.play("talk1")
	_tick(d7, 3.0)
	d7.play("pauser") # paused...
	d7.play("ender")  # ...then ended while paused
	_tick(d7, 4.0)
	d7.resume("talk1")
	_tick(d7, 1.0)
	_check("ended talk never comes back", not d7.is_playing("talk1"))
	_check("ended once-talk counts as heard", d7.has_heard("talk1") and not mem7.has("dialogue_resume"))
	_check("ended once-talk can't replay", not d7.play("talk1"))
	var d8 := _make({})
	d8.play("talk1")
	d8.play("ender")
	_tick(d8, 4.0)
	_check("ends also stops a talk cut by that event", not d8.is_playing("talk1") and d8._queue.is_empty())

	# recorded voice lines
	var d9 := _make({})
	d9.play("voiced")
	_check("voiced line plays its recording", d9._voice != null and d9._voice.playing)
	_check("voiced line stays up as long as the recording", d9._line_time >= d9._voice_stream.get_length())
	_tick(d9, 2.0)
	_check("short text doesn't end the line before the voice", d9.is_playing("voiced") and d9._current["index"] == 0)
	var voice := d9._voice
	d9.play("event")
	_tick(d9, 0.05)
	_check("cutting a voiced line stops its recording", not voice.playing)
	d9.stop()
	_check("unvoiced lines play no recording", d9.play("talk2") and d9._voice == null)

	# 3D speakers (Martin's basement)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 5) # looks down -Z
	add_child(cam)
	cam.current = true
	var front := Node3D.new()
	add_child(front)
	var behind := Node3D.new()
	behind.position = Vector3(0, 0, 10)
	add_child(behind)
	var d5 := _make({})
	d5.add_speaker("C", front, Vector3(0, 1, 0))
	d5.add_speaker("D", behind)
	d5.load_file("res://sandbox/jakub/dialogue_test/test_lines.json")
	d5._data["c"] = {"priority": 1, "once": false, "ends": PackedStringArray(), "pauses": PackedStringArray(), "lines": [["C", "In front.", -1.0, ""]]}
	d5._data["d"] = {"priority": 1, "once": false, "ends": PackedStringArray(), "pauses": PackedStringArray(), "lines": [["D", "Behind.", -1.0, ""]]}
	d5.play("c")
	d5._update_display()
	_check("3D speaker in front of the camera -> bubble", d5._bubble.visible)
	d5.stop()
	d5.play("d")
	d5._update_display()
	_check("3D speaker behind the camera -> subtitle", d5._subtitle.visible and not d5._bubble.visible)

	print("RESULT: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit()


func _make(mem: Dictionary) -> Dialogue:
	var d: Dialogue = DialogueScene.instantiate()
	d.lines_file = "res://sandbox/jakub/dialogue_test/test_lines.json"
	d.process_mode = Node.PROCESS_MODE_DISABLED # time is driven by _tick()
	add_child(d)
	d.memory = mem
	d.add_speaker("A", _a, Vector2(0, -60))
	d.add_speaker("B", _b, Vector2(0, -60))
	d.add_speaker("Far", _far)
	return d


func _tick(d: Dialogue, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		d._process(0.05)
		t += 0.05


func _marker(pos: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = pos
	add_child(n)
	return n


func _act1_ok() -> bool:
	var d: Dialogue = DialogueScene.instantiate()
	d.lines_file = "res://content/dialogue/act1.json"
	add_child(d)
	var missing := ACT1_IDS.filter(func(id: String) -> bool: return not d._data.has(id))
	for id: String in d._data:
		for other: String in d._data[id]["ends"] + d._data[id]["pauses"]:
			if not d._data.has(other):
				missing.append("%s -> %s" % [id, other])
	if not missing.is_empty():
		print("  missing: ", missing)
	d.queue_free()
	return missing.is_empty()


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
