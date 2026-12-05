# Story state — the whole game across 2D acts and the 3D basement

**Owner:** martin

`story_state.gd` holds what has to survive from act to act. It uses static vars with no autoload, the same pattern as the outside acts' `State` (which resets at every new act, so it can't do this). Use it through a preload:

```gdscript
const Story := preload("res://scripts/story/story_state.gd")
```

## Flow

```
basement meeting 1 → act 1 (book) → meeting 2 → act 2 (bones) → meeting 3 → act 3 (dog) → meeting 4 → act 4 (girl) → meeting 5 (ending) → main menu
```

| Who | Calls | Effect |
|---|---|---|
| End of each act (`_deliver()` in `level_book`, `level_bones`, `level_dog`, `level_girl`) | `Story.deliver(act, not fake)` | Remembers real/fake for that item; the next meeting is `act + 1` |
| `OutsideLevel` (pressing interact on the end screen) | `Story.go_to_basement()` | Loads `scenes/basement/basement.tscn` |
| Basement (`scripts/basement/basement.gd`) | reads `meeting`, `brought_real` and `actions`; appends every action it triggers to `actions` | Plays the right meeting, with earlier actions already in place |
| Basement door | `Story.next_scene()` | The act this meeting demanded the item for; after meeting 5, the main menu (and `reset()`) |

## API

| | |
|---|---|
| `active: bool` | True once the story flow runs (game start, a delivery, or the basement entered through it). False only before the game starts or after the ending; the basement sets it on start unless its `playtest` export is ticked. |
| `meeting: int` | The basement meeting to play next (1–5). |
| `brought_real: Array[bool]` | Index = meeting − 1 (meeting 1 has no item). |
| `actions: PackedStringArray` | Shoggoth actions that already happened, repeats included. |
| `deliver(act, real)`, `go_to_basement()`, `next_scene() -> String`, `fakes() -> int`, `reset()` | |
| `ACTS`, `BASEMENT`, `AFTER_ENDING` | The scene paths in story order. |

## Game start

The game starts in the basement (agreed with Filip; cutscenes may come before it later):
- `project.godot`'s main scene is `scenes/basement/basement.tscn`. Whenever the basement is started directly (F5, F6, exported build), it resets the story and plays meeting 1, unless its `playtest` export is ticked (editor runs only).
- The main menu's **Play** calls `Story.reset()` then `Story.go_to_basement()` (when its `game_scene` export is empty, the default).
