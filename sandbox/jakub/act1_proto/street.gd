extends "res://sandbox/jakub/act1_proto/proto_level.gd"
## Act 1 prototype, scene 1: the street (your house → girl's house → old man's house).
## Beats 1–3 and 7–9 of doc/act1_jakub.md. Tweak the numbers below.

const HOUSE_SCENE := "res://sandbox/jakub/act1_proto/house.tscn"

const HATCH_X := 230.0
const GIRL_WINDOW := Vector2(530.0, -200.0)
const BEDSIDE_LAMP := Vector2(515.0, -180.0) # inside her window, low enough to reach from the street
const FLICKERS_NEEDED := 3
const HEDGE := Rect2(950.0, -40.0, 310.0, 40.0) # x 950–1260, 40 px tall
const OLD_MAN_WINDOW_X := 1180.0
const PORCH_LAMP := Vector2(1330.0, -95.0)
const DOOR_X := 1365.0
const SIDE_YARD_X := 1640.0

var _window_man # proto_npc.gd instance
var _girl_window_light: Dictionary
var _flickers := 0


func _build() -> void:
	bounds = Vector2(60.0, 1920.0)

	# --- your house + basement hatch (checkpoint A)
	add_decor(Rect2(-200.0, -260.0, 460.0, 260.0), Color(0.09, 0.09, 0.1))
	add_decor(Rect2(HATCH_X - 35.0, -14.0, 70.0, 14.0), Color(0.3, 0.3, 0.3))
	add_label(Vector2(HATCH_X - 60.0, -30.0), "basement hatch")
	add_label(Vector2(70.0, -280.0), "← clinic & graveyard (night 2)")
	add_spawn("start", HATCH_X)
	add_interact(HATCH_X, "Give the bogeyman what you carry", _deliver, _carrying_something)

	# --- girl's house
	add_decor(Rect2(380.0, -300.0, 300.0, 300.0), Color(0.1, 0.1, 0.11))
	add_decor(Rect2(GIRL_WINDOW - Vector2(30.0, 30.0), Vector2(60.0, 60.0)), Color(0.55, 0.48, 0.3))
	add_label(GIRL_WINDOW + Vector2(-30.0, -40.0), "girl's window")
	# Way there: her bedside lamp is on (mother is with her). Way back: it's dark, she's awake
	# in bed. Flicker the lamp with the tentacle to make her open the window (good-deed signal).
	var lamp_on := not State.flag("book_taken") or State.flag("girl_window_open")
	add_light("bedside", BEDSIDE_LAMP, 28.0, lamp_on, Vector2(500.0, 560.0), false, true, _on_bedside_toggled)
	_girl_window_light = add_light("girl_window", GIRL_WINDOW, 260.0, State.flag("girl_window_open"))
	add_trigger(450.0, 620.0, _girl_way_there, _not_flag.bind("book_taken"))
	add_trigger(380.0, 700.0, _girl_awake_hint, _girl_waiting_for_signal)
	add_trigger(430.0, 640.0, _girl_way_back, _girl_can_talk)
	add_interact(GIRL_WINDOW.x, "Give the book to the girl", _give_book, _girl_can_take_book)

	# --- broken streetlamp (decor)
	add_decor(Rect2(800.0, -190.0, 7.0, 190.0), Color(0.05, 0.05, 0.05))

	# --- old man's house: hedge, window, porch lamp, door
	add_decor(Rect2(1060.0, -300.0, 460.0, 300.0), Color(0.1, 0.1, 0.11))
	add_decor(Rect2(OLD_MAN_WINDOW_X - 35.0, -145.0, 70.0, 75.0), Color(0.3, 0.27, 0.2))
	add_decor(Rect2(DOOR_X - 22.0, -85.0, 44.0, 85.0), Color(0.18, 0.17, 0.15))
	add_cover(HEDGE)
	add_label(Vector2(HEDGE.position.x, -60.0), "hedge (crouch inside)")
	add_light("porch", PORCH_LAMP, 130.0, true, NO_CLIP, false, true, _on_porch_toggled)
	add_label(PORCH_LAMP + Vector2(-30.0, -20.0), "porch lamp")
	add_interact(DOOR_X, "Sneak inside", goto_scene.bind(HOUSE_SCENE, "front"), _not_flag.bind("book_taken"))
	add_spawn("porch", DOOR_X + 105.0) # just outside the porch light

	_window_man = add_npc("Old man", OLD_MAN_WINDOW_X, 45.0)
	_window_man.position.y = -70.0 # stands inside the window
	_window_man.facing = 0
	_window_man.view_range = 320.0
	_window_man.candle_radius = 160.0
	if State.flag("book_taken"):
		_window_man.active = false # he's busy in the study now
	else:
		_window_man.active = false
		_window_man.run([
			{"wait": 2.0},
			{"show": OLD_MAN_WINDOW_X},
			{"say": "Buddy? …Is that you, boy?"},
			{"wait": 2.5},
			{"hide": true},
			{"wait": 5.0},
			{"show": OLD_MAN_WINDOW_X},
			{"say": "(whistles) You always came back when I whistled…"},
			{"wait": 2.5},
			{"hide": true},
			{"wait": 3.0},
		], true)

	# --- side yard (checkpoint E after the study window)
	add_decor(Rect2(1580.0, -60.0, 260.0, 8.0), Color(0.05, 0.05, 0.05))
	add_decor(Rect2(1690.0, -58.0, 36.0, 40.0), Color(0.85, 0.85, 0.8))
	add_label(Vector2(1650.0, -75.0), "LOST DOG – BUDDY")
	add_spawn("side_yard", SIDE_YARD_X)
	add_label(Vector2(1780.0, -280.0), "park (night 3) →")


func _after_spawn() -> void:
	if State.checkpoint == "start" and not State.flag("intro_done"):
		State.set_flag("intro_done")
		State.save_checkpoint(State.checkpoint)
		say("Bogeyman", "EVERYTHING WILL BE OK… IF YOU BRING ME A BOOK OF FAIRY TALES.")


# ---------------------------------------------------------------- beats

func _girl_way_there() -> void:
	say("Mother", "No story tonight, sweetie. Your book got soaked in the rain.")
	say("Girl", "But I can't sleep without a story…")
	say("Mother", "Just close your eyes. There's nothing out there.")
	say("Girl", "There is. A shadow. Under my window.")


## Subtle hint on the way back: she's awake behind the dark window.
func _girl_awake_hint() -> void:
	say("Girl", "(whispering, inside) …can't sleep… can't sleep…")


## The good-deed signal: flicker her bedside lamp until she comes to the window.
func _on_bedside_toggled(_on: bool) -> void:
	if not _girl_waiting_for_signal():
		return
	_flickers += 1
	if _flickers == 1:
		say("Girl", "(inside) …Mom?")
	elif _flickers == 2:
		say("Girl", "(inside) …Is someone there?")
	elif _flickers >= FLICKERS_NEEDED:
		State.set_flag("girl_window_open")
		set_light(_girl_window_light, true)
		say("", "(She opens the window and leans out. Her light falls on the street.)")
		say("Girl", "Is it you? The shadow? …I'm not scared of you.")


func _girl_way_back() -> void:
	say("Girl", "Hey! …Are you the shadow?")
	say("Girl", "No… you're just a kid.")
	if State.flag("has_book"):
		say("Girl", "Is that… a storybook? Can I have it? Please? I can't sleep.")


func _give_book() -> void:
	State.set_flag("has_book", false)
	State.set_flag("has_comic")
	State.set_flag("gave_book")
	say("Girl", "Thank you! You can have this, it's boring anyway.")
	say("", "(You got the girl's comic.)")


func _on_porch_toggled(on: bool) -> void:
	if not on and _window_man.active:
		say("Old man", "Bulb's gone again…")


func _deliver() -> void:
	var fake := State.flag("has_comic")
	var text := "You give the bogeyman the %s.\n\"…FAIRY TALES. GOOD.\"\n\n" % ("COMIC" if fake else "BOOK")
	if fake:
		text += "It couldn't tell the difference.\nGood deed done (fakes: 1 / 1)."
	else:
		text += "The girl still can't sleep.\n(fakes: 0 / 1)"
	freeze_with_message(text + "\n\nPress R to play again")


# ---------------------------------------------------------------- conditions

func _not_flag(flag_name: String) -> bool:
	return not State.flag(flag_name)


func _carrying_something() -> bool:
	return State.flag("has_book") or State.flag("has_comic")


func _girl_waiting_for_signal() -> bool:
	return State.flag("book_taken") and not State.flag("girl_window_open")


func _girl_can_talk() -> bool:
	return State.flag("girl_window_open") and not State.flag("gave_book")


func _girl_can_take_book() -> bool:
	return State.flag("girl_window_open") and State.flag("has_book") and not State.flag("gave_book")
