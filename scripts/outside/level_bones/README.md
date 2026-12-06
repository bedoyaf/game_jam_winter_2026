# level_bones: act 2 (clinic and graveyard)

Owner: **jakub**. Design: Jakub's level sketch "LEVEL: Skeleton" (it differs from `doc/design_jakub.md`, see the progress file's doc deviations).

## Run
Open `scenes/outside/level_bones/level_bones.tscn` and press **F6**. A/D walk · S crouch · E interact · left click: tentacle. You start at the hatch and walk **left**.
Test: `godot --headless --path . res://sandbox/jakub/bones_test/bones_selftest.tscn` (a full playthrough, 42 checks).

## Beats (way there, right to left; x in prototype px)

| # | Where (x) | What | How to pass |
|---|---|---|---|
| 1 | Clinic, −1650…−560 | The doctor sits on his bench (−1085) under his lamp, watching the street. The lamp lights the street up to a switch (−564). | Tentacle the switch from the dark. He takes a candle and walks to relight it: hide in the bushes (−830…−730) while he passes, then run left before he comes back. |
| 2 | Booth, −2080…−1940 | The guard sleeps. His radio is a tentacle target. | Just walk past. The radio wakes him: caught (teaches you not to touch everything). |
| 3 | Lookout, −2660 | Pete stands under a tall lamp, facing you. The lamp is out of reach from the gravestones (−2450…−2350). | Crouch in the gravestones, tentacle the eyes in the tree (−2515): he runs. |
| 4 | Cinema 1, −3617…−3150 | Projector faces left, Ben and Lucy watch with their backs to you. Switching it off = caught. | From the crates (−3230…−3090), reach into the beam in front of the lens: a shadow on the screen, they run. |
| 5 | Cinema 2, −4450…−3900 | Projector faces right, Max, Ivy and Sam face you. The lamp at the screen lights over the graveyard bushes (`ignores_cover`). Here you crawl **in front of** the bushes, the kids and projector behind them. | Switch the lamp off (stand at about −3800, out of their sight), crawl along the bushes (standing up in the beam = caught), reach into the beam behind them. |
| 6 | −4600 | Max drops the skull behind the projector, past the bushes. | `[E] Take the skull`. Holding it you're drawn **behind** the bushes again, in the projector's layer: walking back through the beam throws your shadow (`FRONT_Z` in `level_bones.gd`). |

**Way back:** the kids are gone, the guard still sleeps, and the doctor dozed off on his bench in the dark (his lamp is off). The racket wakes the **guard** for good: the sleeping `Guard` hides, his radio goes dark and stops working, and he patrols the graveyard gate as the `Watchman` node (its `PointA`/`PointB` markers) with a flashlight, grumbling about kids; slip past behind him or crouch in the new `GateBushes`. **Good deed:** switch his lamp on with the tentacle (the light switch), walk up to him, and when he has asked about the skull, `[E] Give the skull to the doctor`. You get his plastic skull. Deliver at the hatch.

Checkpoints (spawns): `start`, `patrol` (past the patrol), `clinic`, `gate`, `cinema`, `wall`.
The patrol has `touch_range`: right next to him and not in a cover = caught, even in the dark.
The doctor (way there) starts talking once he's on screen (`DOCTOR_SEEN`). The guard's radio plays
`radio_music.wav` (`OutsideLevel.play_radio_music`) until he switches it off.

## Where things are
- **Town (shared by all acts), `scenes/outside/street/street.tscn`:** clinic, its lamp, switch, bushes; booth and booth lamp; gate, fence, gravestones, tree; graveyard lamps; gravestone and graveyard-bush covers (`GraveWall`, drawn as bushes).
- **This scene:** the people (`npc.gd`, grey boxes; all found through group `npc`, so a new NPC needs no code; `Patrol` walks between its two markers in front of the clinic), the guard's radio, the tree's eyes, the crates, both projectors (`scenes/outside/projector/`), the skull, spawns, bounds.
- **Lines:** `content/dialogue/act2.json` (drafted by Claude; rewrite if the jam rules count writing).
- **Flags:** `pete_fled`, `cinema_1_fled`, `cinema_2_fled`, `skull_taken`, `has_skull`, `doctor_awake`, `gave_skull`, `has_plastic_skull`.

## Placeholders
Radio: `objects/switch_radio` + `objects/radio_static` (faded out when the guard dozes off again). No kid sounds yet. Art in: the doctor (`animated_npc.gd`, idle `doctor_idle1–9`), the kids (`animated_npc.gd`, bouncing idle: Pete/Ben/Max = `child3`, Lucy/Ivy = `child2`, Sam = `child1`) and the radio (`Radio/Art`). The guard, patrol, tree eyes, skull and tentacle shadow are still grey boxes or code-drawn (`sandbox/jakub/art_list.md`).

**Tuning in the editor:** covers are any Control in group `cover` (Ctrl+D a cover and the copy works too). NPCs catch you only after seeing you lit for their `notice_time` (0.1 s). The doctor's bench = where his node stands; his sitting view = his `view_range`. The doctor's walk-to spot is the `Spots/SwitchSpot` Marker2D. Kids who flee dash off to the left, far faster than you walk, play their frames fast and fade out (`flee_speed`, `flee_time`, `flee_fps`). Candle, guard view/flashlight and the flee settings are exports on the `LevelBones` root. Trigger x ranges are still constants in `level_bones.gd`.

**Swapping art:** NPCs: set `texture` (+ `figure_rect`). Covers: keep the rect (it is the hiding area), set its color alpha to 0 and add a sprite child. Projector: see `scripts/outside/projector/README.md`. Radio, tree eyes, skull: replace the ColorRect children of those nodes.
