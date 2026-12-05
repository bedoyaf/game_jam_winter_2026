extends "res://sandbox/jakub/act1_proto/proto_level.gd"
## Act 1 prototype, scene 2: old man's house (hallway → living room → study).
## Beats 4–6 of doc/act1_jakub.md. Tweak the numbers below.
##
## Prototype change vs. the doc: the bookshelf is next to the study door and the window is
## latched until the old man opens it ("Stuffy in here…"), so you can't just grab the book
## and jump out; you have to hide.

const STREET_SCENE := "res://sandbox/jakub/act1_proto/street.tscn"

const HALL_WINDOW_X := 90.0
const KITCHEN_BACK_DOOR_X := 300.0
const RADIO := Vector2(600.0, -60.0)
const CHAIR_X := 860.0
const FLOOR_LAMP := Vector2(900.0, -110.0)
const SHELF_X := 1015.0
const DESK := Rect2(1110.0, -45.0, 100.0, 45.0)
const DESK_LAMP := Vector2(1185.0, -75.0)
const WINDOW_X := 1280.0

var _doctor # proto_npc.gd instances
var _study_man
var _floor_lamp: Dictionary
var _book_decor: Dictionary
var _radio_busy := false


func _build() -> void:
	bounds = Vector2(30.0, 1290.0)
	background = Color(0.3, 0.31, 0.34)
	var wall := Color(0.06, 0.06, 0.06)

	# --- shell
	add_decor(Rect2(-40.0, -260.0, 1380.0, 30.0), wall) # ceiling
	add_decor(Rect2(-40.0, -260.0, 60.0, 260.0), wall) # left outer wall
	add_decor(Rect2(395.0, -260.0, 10.0, 160.0), wall) # hallway | living room
	add_decor(Rect2(955.0, -260.0, 10.0, 160.0), wall) # living room | study
	add_decor(Rect2(1300.0, -260.0, 40.0, 260.0), wall) # right outer wall
	add_decor(Rect2(1302.0, -150.0, 36.0, 80.0), Color(0.2, 0.24, 0.3)) # study window
	add_label(Vector2(150.0, -270.0), "HALLWAY")
	add_label(Vector2(620.0, -270.0), "LIVING ROOM")
	add_label(Vector2(1090.0, -270.0), "STUDY")

	# --- hallway (beat 4)
	add_spawn("front", 60.0)
	add_interact(40.0, "Leave by the front door", goto_scene.bind(STREET_SCENE, "porch"))
	add_decor(Rect2(HALL_WINDOW_X - 30.0, -150.0, 60.0, 70.0), Color(0.2, 0.24, 0.3))
	add_decor(Rect2(KITCHEN_BACK_DOOR_X - 20.0, -90.0, 40.0, 90.0), Color(0.15, 0.15, 0.17))
	add_label(Vector2(KITCHEN_BACK_DOOR_X - 40.0, -100.0), "to kitchen")
	# The old man stays in the kitchen; you only overhear him (no hallway patrol).
	add_trigger(150.0, 260.0, _overhear, _not_flag.bind("heard_talk"))

	# --- living room (beat 5)
	add_checkpoint("living_room", 430.0)
	add_decor(Rect2(RADIO.x - 25.0, -110.0, 50.0, 110.0), Color(0.15, 0.15, 0.17))
	add_label(Vector2(RADIO.x - 25.0, -120.0), "kitchen")
	add_device(RADIO, _on_radio)
	add_label(RADIO + Vector2(-18.0, 30.0), "radio")
	_floor_lamp = add_light("floor", FLOOR_LAMP, 400.0, true, Vector2(400.0, 960.0), false, true, _on_floor_lamp)
	add_label(FLOOR_LAMP + Vector2(-30.0, -20.0), "floor lamp")
	add_decor(Rect2(CHAIR_X - 20.0, -45.0, 50.0, 45.0), Color(0.12, 0.1, 0.1)) # armchair

	_doctor = add_npc("Doctor", CHAIR_X, 50.0)
	_doctor.facing = -1
	_doctor.view_range = 520.0
	_doctor.clip = Vector2(400.0, 960.0)
	_doctor.speed = 80.0

	# --- study (beat 6)
	add_checkpoint("study", 985.0)
	add_decor(Rect2(SHELF_X - 25.0, -170.0, 50.0, 170.0), Color(0.12, 0.09, 0.07)) # bookshelf
	_book_decor = {"rect": Rect2(SHELF_X - 5.0, -110.0, 10.0, 22.0), "color": Color(1.0, 0.8, 0.3)}
	if not State.flag("book_taken"):
		decor.append(_book_decor)
	add_interact(SHELF_X, "Take the fairy-tale book", _take_book, _not_flag.bind("book_taken"))
	add_cover(DESK)
	add_label(Vector2(DESK.position.x - 10.0, -60.0), "desk (crouch under)")
	add_light("desk", DESK_LAMP, 260.0, true, Vector2(960.0, 1300.0), true, true)
	add_label(DESK_LAMP + Vector2(-30.0, -20.0), "desk lamp")
	add_label(Vector2(WINDOW_X - 50.0, -160.0), "window (latched)")
	add_interact(WINDOW_X, "Climb out of the window", goto_scene.bind(STREET_SCENE, "side_yard"),
			_has_flag.bind("window_open"))

	_study_man = add_npc("Old man", 975.0)
	_study_man.active = false
	_study_man.facing = 1
	_study_man.candle_radius = 120.0
	_study_man.view_range = 300.0
	_study_man.clip = Vector2(960.0, 1300.0)
	_study_man.speed = 60.0


# ---------------------------------------------------------------- beats

func _overhear() -> void:
	State.set_flag("heard_talk")
	say("Old man", "(from the kitchen) Twelve years he slept at my feet. Then one night he just… ran.")
	say("Doctor", "He'll come back, Walter. Dogs do.")
	say("Doctor", "Meanwhile I'm teaching anatomy with a plastic skeleton missing half its ribs.")
	say("Doctor", "The students call him Mr. Bones. They laugh more than they learn.")
	say("Old man", "(from the kitchen) So get them a real one.")
	say("Doctor", "Ha! From where, the graveyard?")


func _on_radio() -> void:
	if _radio_busy or not _doctor.active or not _doctor.is_idle():
		return
	_radio_busy = true
	say("Radio", "KSSHHH… and now, the evening news…")
	_doctor.run([
		{"wait": 0.8},
		{"say": "Walter, your radio's acting up again!"},
		{"walk": RADIO.x},
		{"hide": true},
		{"wait": 5.0},
		{"call": _radio_off},
		{"show": RADIO.x},
		{"walk": CHAIR_X},
		{"face": -1},
	])


func _radio_off() -> void:
	_radio_busy = false
	say("Doctor", "There. Peace and quiet.")


## The trap: snuffing the floor lamp doesn't help, he just turns it back on.
func _on_floor_lamp(on: bool) -> void:
	if on or not _doctor.active or not _doctor.is_idle():
		return
	_doctor.run([
		{"say": "These old fuses…"},
		{"wait": 1.0},
		{"walk": FLOOR_LAMP.x},
		{"face": 1},
		{"wait": 1.0},
		{"call": set_light.bind(_floor_lamp, true)},
		{"walk": CHAIR_X},
		{"face": -1},
	])


func _take_book() -> void:
	State.set_flag("book_taken")
	State.set_flag("has_book")
	_book_decor["color"] = Color(0, 0, 0, 0)
	say("Old man", "(from the kitchen) Doctor? Did you take something from the study?")
	_study_man.run([
		{"wait": 3.0},
		{"show": 975.0},
		{"face": 1},
		{"walk": SHELF_X},
		{"wait": 1.0},
		{"say": "Martha's book… gone?"},
		{"wait": 2.0},
		{"say": "…No. I must have moved it. I'm getting old."},
		{"wait": 1.5},
		{"walk": WINDOW_X - 10.0},
		{"say": "Stuffy in here…"},
		{"wait": 1.0},
		{"call": _open_window},
		{"walk": 975.0},
		{"hide": true},
	])


func _open_window() -> void:
	State.set_flag("window_open")
	say("", "(He opened the window.)")


# ---------------------------------------------------------------- conditions

func _not_flag(flag_name: String) -> bool:
	return not State.flag(flag_name)


func _has_flag(flag_name: String) -> bool:
	return State.flag(flag_name)
