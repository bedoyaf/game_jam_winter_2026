# Outside (2D town)

Owner: **filip** (player, lighting, snow, lamps, NPCs). `outside_level.gd` added by jakub.

| File / folder | What |
|---|---|
| `outside_level.gd` | `OutsideLevel`: the stealth rules every act level shares (below) |
| `player.gd` | The outside player: walk, crouch, animations, footsteps, snow puffs; camera look-ahead (`look_ahead` = fraction of the screen width it leads in the walking direction, `look_ahead_speed`) |
| `light_source.gd`, `outside_lighting.gd`, `unlit.gd`, `snow.gd` | Lighting, snow, things drawn at full brightness |
| `lamp/`, `park_lamp/`, `tentacle/`, `projector/`, `animated_npc/` | Prefabs (each has a README). `animated_npc/`: `npc.gd` + sprite animation (idle, move, the old man's shaky gait) |
| `street/` | The town street, shared by every act |
| `level_book/` | Act 1. `npc.gd` and `level_book_state.gd` (the state of every act) live here too |
| `level_bones/` | Act 2 |
| `level_dog/` | Act 3 |
| `level_girl/` | Act 4 |

## OutsideLevel (`outside_level.gd`)

The base script of every act level. **Caught** = the player is lit **and** an active NPC sees them (within `view_range`, facing them, inside its `room`). **Lit** = inside an enabled `LightSource`'s range (and spot cone) and its `room` metadata, and not crouched in cover, unless the light has `ignores_cover` metadata. Lights with `harmless` metadata (the act 3 candle) only look lit. An NPC with a `touch_range` also catches you that close, lit or not, unless you're in cover. Getting caught reloads the scene at the last checkpoint with the flags from that moment.

A level script `extends OutsideLevel`. In `_ready()` it sets `lines_file`, `npcs` and `covers`, then calls `super()`. It overrides `_build_level()` to set up its beats with:

| Helper | What |
|---|---|
| `add_trigger(x0, x1, action, condition)` | Runs once when the player walks into the x range |
| `add_interact(x, prompt, action, enabled)` | An `[E]` prompt near x |
| `add_checkpoint(id)` | Saves when the player passes the spawn marker `id` |
| `_teleport(id, sound)` | Door: fade, move to spawn `id` |
| `_caught(npc)`, `_end(text)` | Catch the player / end the act (it goes straight to the basement) |
| `play_radio_music(at)`, `stop_radio_music()` | A radio switched on: `radio_music.wav` loops at `at` until switched off |
| `State.flag(name)`, `State.set_flag(name)` | Story flags; they survive the reload after being caught |

Optional overrides: `_check_hints()`, `_carried_item()`, `_is_indoors(x)`, `_before_teleport(id)`, `_caught_line(npc)`.

Scene needs: `%Player` (with a `Camera2D`), `%Tentacle`, `%Snow`, `%Debug`, `%Spawns` (a `Marker2D` per spawn id, including `start`). Copy the setup of `level_bones.tscn`, or instance `scenes/outside/street/street.tscn` for the town.

Units: prototype px × `S` (`S` = 990 / 56).
