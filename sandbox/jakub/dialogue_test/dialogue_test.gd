extends Node2D
## Playable test for the Dialogue prefab (sandbox only). F6, then press the keys shown.
## Speaker B walks back and forth and leaves the screen: its lines switch to subtitles.
## With user arg --shot=<png path> it plays a demo and saves a screenshot, then quits.

const DialogueScene := preload("res://scenes/dialogue/dialogue.tscn")
const KEYS := {
	KEY_1: "bark", KEY_2: "talk1", KEY_3: "talk2", KEY_4: "event",
	KEY_5: "narration", KEY_6: "long", KEY_7: "bark_far",
}

var _dialogue: Dialogue
var _a: Node2D
var _b: Node2D
var _t := 0.0
var _log: Label


func _ready() -> void:
	_a = _person(Vector2(500, 900), Color(0.15, 0.15, 0.2))
	_b = _person(Vector2(1300, 900), Color(0.2, 0.12, 0.12))
	_dialogue = DialogueScene.instantiate()
	_dialogue.lines_file = "res://sandbox/jakub/dialogue_test/test_lines.json"
	add_child(_dialogue)
	_dialogue.add_speaker("A", _a, Vector2(0, -230))
	_dialogue.add_speaker("B", _b, Vector2(0, -230))
	_dialogue.line_started.connect(func(id: String, i: int, who: String, _text: String) -> void:
		_log.text = "playing %s, line %d (%s)" % [id, i + 1, who])
	var help := Label.new()
	help.position = Vector2(20, 20)
	help.text = "1 bark   2 talk1 (once)   3 talk2   4 event   5 narration   6 long line   7 off-screen bark   0 stop"
	add_child(help)
	_log = Label.new()
	_log.position = Vector2(20, 50)
	add_child(_log)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_demo(arg.trim_prefix("--shot="))


func _process(delta: float) -> void:
	_t += delta
	_b.position.x = 1300.0 + sin(_t * 0.4) * 900.0 # walks off the right edge and back


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_0:
		_dialogue.stop()
	elif KEYS.has(key.keycode):
		var ok := _dialogue.play(KEYS[key.keycode])
		_log.text = "%s -> %s" % [KEYS[key.keycode], "played/queued" if ok else "DROPPED"]


func _person(pos: Vector2, color: Color) -> Node2D:
	var n := Node2D.new()
	n.position = pos
	var body := ColorRect.new()
	body.color = color
	body.position = Vector2(-40, -200)
	body.size = Vector2(80, 200)
	n.add_child(body)
	add_child(n)
	return n


func _demo(path: String) -> void:
	_t = PI / 0.8 # B off screen
	_dialogue.play("long")
	await get_tree().create_timer(0.5).timeout
	_dialogue.play("narration")
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png(path.get_basename() + "_bubble.png")
	_dialogue.stop()
	_dialogue.play("talk2") # B is off screen -> subtitle
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(path.get_basename() + "_subtitle.png")
	get_tree().quit()
