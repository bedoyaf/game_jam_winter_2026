# Act 1 prototype (sandbox, jakub)

A barebones, grey-box playtest of act 1 (`doc/act1_jakub.md`). It's only for testing whether the puzzle flow is fun, not for shipping. Game code must never reference this folder.

## Run it

Open `sandbox/jakub/act1_proto/street.tscn` and press **F6**. You can also open `house.tscn` to start inside the house.

| Key | Action |
|---|---|
| A / D (or arrows) | Walk |
| S / Ctrl (hold) | Crouch |
| E / W | Interact (door, book, girl, hatch) |
| Left click | Tentacle (hover a lamp or the radio inside the circle). On the way back, flicker the girl's bedside lamp 3× to call her to the window |
| R | Restart the whole act |

**HUD:** shows whether you're `LIT`, what you're carrying, and the last checkpoint.
- A yellow outline around you means you're lit.
- A white outline means you're hidden in cover.
- Red lines show where each NPC is looking.

## Rules in the prototype

- **Caught** = you're lit, **and** an NPC is facing you within their view range (the red line). Then you restart at the last checkpoint.
- **Crouching inside low cover** (hedge, desk) hides you from every light except the desk lamp, which shines down over the desk.
- **Each NPC only sees inside its own room.**

## Files

| File | What |
|---|---|
| `proto_level.gd` | Base: player, light/vision checks, triggers, interactions, subtitles, HUD, drawing |
| `proto_npc.gd` | NPC that runs simple step lists (`walk`, `wait`, `say`, `face`, `hide`, `show`, `call`) |
| `proto_state.gd` | Static state between scenes (flags, spawn, checkpoint) |
| `street.gd` / `.tscn` | Your house, girl's house, old man's house exterior, side yard |
| `house.gd` / `.tscn` | Old man's house: hallway, living room, study |

All positions and timings are constants at the top of `street.gd` and `house.gd`. Tweak them there.

## Differences from the doc

- **Input actions** (`proto_*`) are created in code at runtime, so the prototype doesn't need to change `project.godot`.

Uses the tentacle prototype from `scenes/outside/tentacle/`.
