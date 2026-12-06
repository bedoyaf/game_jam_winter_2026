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
| `clinic_lamp: Lamp` | The doctor's lamp on the clinic wall, a spot aimed right down the street (act 2) |
| `light_switch: TentacleTarget` | Switch at the far end of the clinic lamp's light |
| `clinic_bushes`, `lookout_graves`, `grave_wall: Control` | Covers in the west end |
| `grave_lamp_1`, `grave_lamp_2: Lamp` | Graveyard lamps (the second has `ignores_cover`: it lights over the graveyard bushes, `grave_wall`) |
| `garden_gate: CanvasItem` | The old man's garden gate, hidden = open (act 3) |
| `garden_gate_bar_x() -> float` | World x of the shut gate's bar (its drawing is just that bar); put the gate's collision there |
| `gate_button: TentacleTarget` | Button on the old man's house wall that works the gate |
| `park_lamps: Array[ParkLamp]` | The 7 park lamps, west to east (`scripts/outside/park_lamp/`); 0 is lit at the entrance, 5 is the trap |

No signals. Lamps and tentacle targets inside the street register themselves through their groups (`light`, tentacle targets), so lighting and the tentacle find them without wiring.

## Units

World units, floor at y = 0, positions are prototype px × `S` = 990 / 56 (see `scripts/outside/level_book/README.md`). Prototype x: your house −200…260 (hatch 230). West end (act 2): clinic −1650…−560, booth −2080…−1940, gate −2230, graveyard to −4750. East end (act 3): garden 1528–1840 (gate 1792–1840, kennel 1755), park 2060–4800 (lamps 1990…4300, trap bush 3935–4025). Act 1 walks world x ≈ 500–34500 (your house to the fence).

**The forest (act 3's park):** `Park/Trees` holds the tree drawings (a darker back row, then the front row). `ForestBack` (extra parallax bushes and tree shapes) and `ForestFront` (foreground trees, group `outdoor_foreground`) are ParallaxTrees that repeat forever, so `ParkOnly` (`park_only.gd`) fades them in only while the camera is over the park (world x 36400–82000), through their `tint_amount`. Act 2's eyes tree is `EyesTree`.

## Used by

- `scenes/outside/level_book/level_book.tscn` (act 1)
- `scenes/outside/level_bones/level_bones.tscn` (act 2)
- `scenes/outside/level_dog/level_dog.tscn` (act 3)
- `scenes/outside/level_girl/level_girl.tscn` (act 4; the girl's front door `GirlDoor` is at x 400–440)
