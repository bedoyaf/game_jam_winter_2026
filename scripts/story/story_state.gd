extends RefCounted
## The story across the whole game: what was delivered in each 2D act (real or
## fake), which basement meeting comes next, and which shoggoth actions already
## happened. Static vars, no autoload (same pattern as the outside acts' State),
## so it survives scene changes. Use through a preload:
##   const Story := preload("res://scripts/story/story_state.gd")
##
## Flow: basement meeting 1 -> act 1 -> meeting 2 -> act 2 -> ... -> act 4 -> meeting 5 (ending).
##   Story.deliver(act, real)   # end of an act (1-4): remember the item, the next meeting is act + 1
##   Story.go_to_basement()     # load the basement for that meeting
##   Story.next_scene()         # after a meeting: the next act, or the main menu after the ending
## See scripts/story/README.md.

const BASEMENT := "res://scenes/basement/basement.tscn"
## The 2D acts in order; act N delivers its item to basement meeting N + 1.
const ACTS := [
	"res://scenes/outside/level_book/level_book.tscn",
	"res://scenes/outside/level_bones/level_bones.tscn",
	"res://scenes/outside/level_dog/level_dog.tscn",
	"res://scenes/outside/level_girl/level_girl.tscn",
]
const AFTER_ENDING := "res://scenes/main_menu.tscn"
## Played the first time you climb out of the basement (after meeting 1), then act 1 (its `next_scene`).  # filip
const FIRST_EXIT_CUTSCENE := "res://scenes/outside/cutscenes/basement_exit_cutscene.tscn"
## Off for now (its timeline is still empty): true plays FIRST_EXIT_CUTSCENE before act 1.  # filip
const PLAY_FIRST_EXIT_CUTSCENE := false
## Cutscene played after the last meeting, per ShoggothMonologue.Ending. An ending without one goes
## straight to its game over screen. Each cutscene goes on to its game over screen itself (its
## `next_scene`), which leads to the menu.
const ENDING_CUTSCENES := {
	ShoggothMonologue.Ending.GOOD: "res://scenes/outside/cutscenes/good_ending_cutscene.tscn",
	ShoggothMonologue.Ending.NEUTRAL: "res://scenes/outside/cutscenes/neutral_ending_cutscene.tscn",
	ShoggothMonologue.Ending.BAD: "res://scenes/outside/cutscenes/bad_ending_cutscene.tscn",
}

## True once the game flow has started (a delivery, or the basement was entered
## through the story). The basement uses its own playtest exports when false
## (e.g. when you press F6 on it directly).
static var active := false
## The basement meeting to play next (1-5).
static var meeting := 1
## brought_real[i]: was the real item brought to meeting i + 1 (index 0, meeting 1, has no item).
static var brought_real: Array[bool] = [true, true, true, true, true]
## Shoggoth actions (permanent effects) that already happened, by tag, repeats included.
static var actions := PackedStringArray()


## End of 2D act `act` (1-4): remember whether the real item was delivered.
static func deliver(act: int, real: bool) -> void:
	active = true
	brought_real[act] = real
	meeting = act + 1


static func go_to_basement() -> void:
	active = true
	# Looked up at call time, so this script also compiles before autoloads exist.
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.get_node("SceneManager").change_scene(BASEMENT)


## Where to go after the current meeting: the act whose item it demanded, or
## the main menu after the last meeting (the ending).
static func next_scene() -> String:
	if meeting == 1 and PLAY_FIRST_EXIT_CUTSCENE:
		return FIRST_EXIT_CUTSCENE  # filip: the first way out of the basement plays a cutscene first
	return ACTS[meeting - 1] if meeting <= ACTS.size() else AFTER_ENDING


static func fakes() -> int:
	return brought_real.count(false)


static func reset() -> void:
	active = false
	meeting = 1
	brought_real = [true, true, true, true, true]
	actions = PackedStringArray()
