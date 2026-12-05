---
paths:
  - "**/*.gd"
  - "**/*.tscn"
  - "**/*.tres"
  - "**/*.gdshader"
  - "project.godot"
---

# Godot 4.7.2 rules

## Godot 4 syntax only
Write code for Godot 4.7.2. LLMs often slip into Godot 3 syntax. Use the Godot 4 forms below. If you're unsure whether an API exists in 4.7.2, say so rather than guess.

| Godot 3 (wrong) | Godot 4 (right) |
|---|---|
| `onready var`, `export var`, `tool` | `@onready var`, `@export var`, `@tool` |
| `yield(obj, "sig")` | `await obj.sig` |
| `connect("sig", self, "_on_x")` | `sig.connect(_on_x)` |
| `emit_signal("sig", a)` | `sig.emit(a)` |
| `KinematicBody2D`, `move_and_slide(vel)` | `CharacterBody2D`: set `velocity`, then `move_and_slide()` |
| `Spatial`, `KinematicBody` | `Node3D`, `CharacterBody3D` |
| `scene.instance()` | `scene.instantiate()` |
| `rand_range`, `deg2rad`, `stepify` | `randf_range`, `deg_to_rad`, `snappedf` |
| `File`, `Directory` | `FileAccess`, `DirAccess` |
| `.empty()` | `.is_empty()` |
| `Tween` node, `interpolate_property` | `create_tween().tween_property(...)` |
| `setget` | property syntax: `var x: int: set = _set_x` |
| `PoolStringArray` etc. | `PackedStringArray` etc. |
| `OS.get_ticks_msec()` | `Time.get_ticks_msec()` |
| `get_tree().change_scene(...)` | `SceneManager.change_scene("name")` (our autoload) |

## GDScript style (match `scripts/`)
- **Formatting:** indent with **tabs**, never spaces.
- **Types:** use static typing everywhere: `var speed := 200.0`, `func hit(dmg: int) -> void:`.
- **Comments:** put a `##` doc comment under `extends` that says what the script is and how to use it.
- **Naming:** files and functions are `snake_case`; nodes and `class_name` are `PascalCase`; private members start with `_`.
- **Signals:** connect them in code inside `_ready()`, as the existing scripts do. Avoid connections made in the editor; they're invisible in diffs.
- **Node references:**
  - `%UniqueName` for nodes inside your own scene
  - `@export var x: Node` for nodes outside it
  - groups (`get_tree().get_nodes_in_group("enemies")`) for discovery
  - `@onready` to cache lookups. Never call `get_node` every frame in `_process`.
- **`class_name` is global** across the whole project. Grep for the name before adding one. Only add it when another script needs the type.

## Resources
- **`.tres` resources are shared by reference.** Changing one at runtime changes it for every instance. Call `duplicate()` before mutating, or set `resource_local_to_scene = true`.

## Hand-editing `.tscn` / `.tres`
- **Keep edits small.** Large scene restructures are better done by the developer in the editor; give them steps.
- **Keep the `[gd_scene ...]` header.** Each `ext_resource` needs a unique `id` within the file.
- **Reference resources by `path="res://..."`.** **Never invent `uid="uid://..."` or `unique_id=` values.** Leave them out; the editor adds them on the next save.
- **Every node's `parent=` path must exist.** On instanced sub-scenes, only override properties; don't redefine their children.
- **After editing, the developer must click Reload in the editor** (see CLAUDE.md A9).

## Generated files
- **`.uid` files** (next to `.gd`/`.gdshader`) and **`.import` files** (next to assets) are created by the editor.
  - Never hand-create, edit or delete them.
  - Commit them together with their script or asset.
  - Move them together with their file.
- **Never touch or commit `.godot/`.**

## Paths, moving and renaming
- **All paths are lowercase `snake_case`, with exact case.** Windows ignores case; Linux and web exports don't, so a wrong case only breaks in the build.
- **Avoid moving or renaming files.** If it's needed, ask the developer to do it in the editor's FileSystem dock, which updates references. If you must do it yourself, grep for every `res://old/path` and fix all of them.

## `project.godot`
- **This is a shared hot file.** Ask first (CLAUDE.md A4), make the smallest edit, and never reorder or reformat it.
- **Input:** read input through **actions** (`Input.is_action_pressed("jump")`), never raw keys. Action names are `snake_case`.
- **Collision:** use the named collision layers from `[layer_names]`. Adding a layer or an action is a shared change.

## Runtime gotchas
- **Pause:** nodes that must keep running while the game is paused need `process_mode = PROCESS_MODE_ALWAYS` (see `pause_menu.tscn`).
- **Autoload order:** don't rely on it. Use `call_deferred` the way `settings.gd` does.
- **Scenes and audio:** use `SceneManager` and `AudioManager` instead of `change_scene_to_file` or ad-hoc audio players. Put audio in `content/sfx/` or `content/music/` and play it by name.
- **Web build:**
  - It uses the Compatibility renderer, so some Forward+ effects and shaders look different or don't work.
  - There are no threads.
  - Audio only starts after the first user input.
  - Keep the web build in mind for visuals.
