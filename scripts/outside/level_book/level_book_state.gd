extends RefCounted
## State of the outside act levels (level_book, level_bones… via OutsideLevel) that survives
## scene reloads: static vars, no autoload. One act at a time; starting a different act resets it.
## Use through a preload: const State := preload("res://scripts/outside/level_book/level_book_state.gd")

## Scene path of the act this state belongs to (OutsideLevel resets the state when another act starts).
static var level := ""
## Spawn point (child name under Spawns) the next load uses.
static var spawn := "start"
## Last checkpoint (a spawn name); caught -> reload here with these flags.
static var checkpoint := "start"
static var flags := {}
static var _saved_flags := {}


static func flag(flag_name: String) -> bool:
	return flags.get(flag_name, false)


static func set_flag(flag_name: String, value := true) -> void:
	flags[flag_name] = value


static func save_checkpoint(id: String) -> void:
	checkpoint = id
	spawn = id
	_saved_flags = flags.duplicate()


static func restore_checkpoint() -> void:
	flags = _saved_flags.duplicate()
	spawn = checkpoint


static func reset() -> void:
	spawn = "start"
	checkpoint = "start"
	flags = {}
	_saved_flags = {}
