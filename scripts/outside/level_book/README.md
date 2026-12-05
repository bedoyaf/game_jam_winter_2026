# level_book — act 1 (street + old man's house)

Owner: **filip**. Design: Jakub (`doc/act1_jakub.md`, `doc/act1_impl_jakub.md`).

Jakub's grey-box prototype rebuilt with real systems: the outside player (CharacterBody2D + sprite), `LightSource`/`Lamp` lights with SDF shadows, the tentacle prefab, and real NPC nodes. The street and the house interior share one scene; the interior sits at `x + HOUSE`, and doors teleport between them with a fade.
The street is the shared `Street` prefab (`scenes/outside/street/street.tscn`, see `scripts/outside/street/README.md`), used by every act; edit the town there. Act 1's own parts (`WindowMan`, `Bounds`) are nodes in this scene.
The general stealth rules (lit, caught, checkpoints, triggers, interacts, HUD) are in `OutsideLevel` (`scripts/outside/outside_level.gd`, see `scripts/outside/README.md`), which `level_book.gd` extends; act 2 uses the same base.

## Run
Open `scenes/outside/level_book/level_book.tscn` and press **F6**. A/D walk · S crouch · E interact · left click: tentacle.

## Files
| File | What |
|---|---|
| `level_book.gd` | Act 1's story beats (extends `OutsideLevel`, which has the lit check, NPC vision → caught, checkpoints, triggers, interacts, HUD) |
| `npc.gd` | NPC that runs step lists (`walk`, `wait`, `say`, `face`, `hide`, `show`, `call`); draws a sprite or a grey box; optional candle light. Inspector `behaviour`: STAND, or PATROL between its Marker2D children (`patrol_wait` s at each; the editor draws the route). `start_behaviour()` resumes it after a scripted `run()`. Every NPC joins group `npc` |
| `level_book_state.gd` | Static flags/spawn/checkpoint that survive the reload after getting caught (no autoload); shared by all acts, reset when a different act starts |

## Rules
- **Lit** = inside an enabled `LightSource`'s `light_range` (and spot cone), inside its `room` metadata x-range, and not crouched in cover (the street's `hedge`, `%Desk`) unless the light has `ignores_cover` metadata.
- **Caught** = lit **and** an active NPC sees you (within `view_range`, facing you, inside its `room`), then reload at the last checkpoint with the flags from that moment.

## Units
Prototype px × `S` = 990 / 56 (the player sprite height ÷ the prototype player height). Trigger and interact x positions are constants at the top of `level_book.gd`. Lights, NPCs, covers and spawns (`%Spawns/<id>`) are nodes in the scene; move them in the editor. Gameplay metadata (Inspector → Metadata) on lights: `room: Vector2`, `ignores_cover: bool`.
