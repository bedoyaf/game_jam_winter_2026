extends SceneTree
## Checks that every bubble of the shoggoth monologue (and the act 3 monster lines) has a recorded voice that loads.
## Run: godot --headless --path . --script res://sandbox/jakub/voice_test/voice_check.gd

const VOICES := "res://content/sfx/characters/monster/voices.json"


func _init() -> void:
	var voices: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VOICES))
	var mono: Resource = load("res://content/cellar/shoggoth_monologue.tres")
	var lists: Array = []
	for m: Resource in mono.get("meetings"):
		for field: String in ["before", "if_real", "if_fake", "after"]:
			lists.append([m.get("title") + " / " + field, m.get(field)])
	for field: String in ["good_ending", "neutral_ending", "bad_ending"]:
		lists.append([field, mono.get(field)])
	var ok := 0
	var bad := 0
	var parser: GDScript = load("res://scripts/shoggoth_monologue/shoggoth_monologue.gd")
	for entry: Array in lists:
		for bubble: String in entry[1]:
			var text: String = parser.parse_bubble(bubble).text
			if text == "":
				continue
			var key := " ".join(text.replace("\n", " ").split(" ", false))
			var sound: String = voices.get(key, "")
			if sound == "" or load("res://content/sfx/%s.ogg" % sound) == null:
				print("MISSING: %s: \"%s\"" % [entry[0], key])
				bad += 1
			else:
				ok += 1
	for park: String in ["park_01", "park_02"]:
		if load("res://content/sfx/characters/monster/%s.ogg" % park) == null:
			print("MISSING: act 3 ", park)
			bad += 1
	print("VOICE CHECK: %d bubbles voiced, %d missing" % [ok, bad])
	quit(1 if bad else 0)
