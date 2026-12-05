# Street: the town, shared by every act

Owner: **jakub** (split out of Filip's `level_book.tscn`). Layout: `doc/design_jakub.md` ("Town layout") and `doc/town_jakub.svg`.

The one street of the town: ground, house fronts, street lamps, the hedge, the girl's window and the basement hatch. **Every act's level instances `scenes/outside/street/street.tscn`**, so when the town's design changes, edit it here once and every act gets the change.

## Use

1. Instance `scenes/outside/street/street.tscn` in the act's level at position (0, 0), named `Street`, with "Access as Unique Name" on.
2. Add everything that belongs to **this act only** to the level, not to the street: NPCs (e.g. act 1's `WindowMan`), triggers and interacts, the `Bounds` that close off the parts of town that aren't open tonight, `Sky`, `Floor`, the player and interiors.
3. Reach the street's parts through the exported members below (`%Street.porch`), never through its internal node paths.

Don't override properties of the street's nodes in a level: an override sticks, so later changes to that node in `street.tscn` won't reach that act. If one act needs a node different (e.g. a lamp that's off), change it from the level's script.

## Public members (`street.gd`, `class_name Street`)

| Member | What |
|---|---|
| `bedside: Lamp` | The girl's bedside lamp (tentacle target; act 1's flicker signal) |
| `girl_window_light: LightSource` | The light on the street when the girl's window is open |
| `porch: Lamp` | The old man's porch lamp |
| `hedge: Control` | Cover for hiding while crouched |

No signals. Lamps and tentacle targets inside the street register themselves through their groups (`light`, tentacle targets), so lighting and the tentacle find them without wiring.

## Units

World units, floor at y = 0, positions are prototype px × `S` = 990 / 56 (see `scripts/outside/level_book/README.md`). Act 1 walks x ≈ 500–34500 (your house to the fence). Act 2 opens the west (graveyard, clinic: x < 0); act 3 the east (park).

## Used by

- `scenes/outside/level_book/level_book.tscn` (act 1)
