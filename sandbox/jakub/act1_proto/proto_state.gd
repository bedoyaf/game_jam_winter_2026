extends RefCounted
## Act 1 prototype: state that survives scene changes (static vars, no autoload).
## Use through a preload: const State = preload("res://sandbox/jakub/act1_proto/proto_state.gd")

## Spawn point id the next loaded scene should use.
static var spawn := "start"
## Last checkpoint (a spawn id); caught -> restart here.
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
