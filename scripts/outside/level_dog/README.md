# level_dog: act 3 (the park)

Owner: **jakub**. Design: Jakub's act 3 sketch (candle, lamps, bogeymen in the dark). It differs from `doc/design_jakub.md`; see the progress file's doc deviations.

## Run
Open `scenes/outside/level_dog/level_dog.tscn` and press **F6**. A/D walk · S crouch · E interact · left click: tentacle. You start at the hatch and walk **right**.
Test: `godot --headless --path . res://sandbox/jakub/dog_test/dog_selftest.tscn` (a full playthrough, 46 checks; it also prints the dark time between each pair of lamps).

## The rule in the park: the dark
Past the park entrance (x 2060) **darkness is the danger**, not being seen. Outside lamplight a dark meter fills: the screen darkens and eyes open around you. After `DARK_TIME` (4 s; 3.2 s once Buddy follows you) the bogeymen eat you, and you reload at the last checkpoint. Back in the light the meter drains twice as fast.
The candle in your hand lights only you (its light has `harmless` metadata). It doesn't count as light.

## Beats (x in prototype px)

| # | Where (x) | What | How to pass |
|---|---|---|---|
| 0 | Girl's window, 530 | She plays hide and seek and mentions Buddy ran into the park. | Walk past. |
| 1 | Park entrance, 1990–2060 | A burning yellow lamp and a candle. | `[E] Take the candle`. Now the tentacle carries its flame to the park lamps. |
| 2 | Park, 2060–4400 | Park lamps (`ParkLamp`): **orange** ones (2500, 2950, 3700) burn 7 s, flicker, go out. **Yellow** ones (3320, 4300) hold. The orange one at 3980 is a **trap**: the bogeyman in the bush next to it blows it out at once (its eyes are visible). | Lamp to lamp: stand in the light, reach the next lamp, run. Skip the trap lamp. |
| 3 | 4400 | Buddy. | Walk up to him: he follows you. **From now on every lamp dies fast** (orange 4 s; the yellow ones now last 5–11 s, random). The way back is the hard part. |
| 4 | The old man's garden, 1528–1840 | Gate button on the house wall (1524), kennel (1755). | Stand in the garden with Buddy behind you and tentacle the button: the gate closes and Buddy goes to his kennel. Reopening it lets him out again. |
| 5 | Old man's door, 1365 | | `[E] Ring the doorbell`. With Buddy locked in, the old man is grateful and holds out the **plush dog** and hands it to you; you carry it to the hatch. Otherwise he asks if you've seen Buddy. |

**End:** deliver at the hatch (230): the plush dog (good deed, fake 1/1) or Buddy himself (fake 0/1).

Checkpoints (spawns): `start`, `park`, `middle` (3320), `dog` (4300). Respawning at a park checkpoint lights its lamp, so you never start in the dark.

## Where things are
- **Town (shared by all acts), `scenes/outside/street/street.tscn`:** the garden gate, gate button, kennel, park trees, trap bush, and the 7 park lamps (`%Street.park_lamps`, `garden_gate`, `gate_button`).
- **This scene:** Buddy and the old man (`animated_npc.gd`), the plush dog (`%Plush` in his hands, `%HeldPlush` in yours), the candle, the hand flame (child of the player), the trap bush's eyes, spawns, bounds.
- **Lines:** `content/dialogue/act3.json` (drafted by Claude; rewrite if the jam rules count writing).
- **Flags:** `has_candle`, `dog_found`, `gate_closed`, `dog_locked`, `gave_dog`, `has_plushie`.

## Tuning (constants at the top of `level_dog.gd`)
`DARK_TIME`, `DARK_TIME_BACK`, `ORANGE_BURN_BACK`, `HOLD_BURN_BACK`, `FOLLOW_GAP`, `DOG_SPEED`. Lamp burn times and positions are on the `ParkLamp` instances in `street.tscn`. The tightest gap is the way back from lamp 6 to lamp 4 (3.0 s of 3.2 s); the test prints every gap.

## Placeholders
The candle and flames are boxes. There's no doorbell or dog sound yet (it uses the lamp click and a creak). Art: `sandbox/jakub/art_list.md`.
