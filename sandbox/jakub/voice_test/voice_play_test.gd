extends Node
## Plays two monster bubbles through the basement's _speak() and checks the voice starts and is cut by the next one.

func _ready() -> void:
	var b: Node = load("res://scenes/basement/basement.tscn").instantiate()
	add_child(b)
	await get_tree().process_frame
	b.call("_speak", "WHO DARES APPROACH?")
	var first: AudioStreamPlayer = b.get("_voice")
	print("first: ", first != null and first.playing, " ", first.stream.resource_path if first else "")
	await get_tree().create_timer(0.3).timeout
	b.call("_speak", "YOU.")
	var second: AudioStreamPlayer = b.get("_voice")
	print("second: ", second != null and second.playing, " ", second.stream.resource_path if second else "",
		" | first cut: ", not (first.playing and first.stream.resource_path.ends_with("m1_before_01.ogg")))
	b.call("_speak", "NOT A LINE")
	print("unknown text -> ", b.get("_voice"))
	print("VOICE PLAY TEST DONE")
	get_tree().quit()
