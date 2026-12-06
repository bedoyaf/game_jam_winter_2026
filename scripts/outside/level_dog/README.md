# level_dog: act 3 (the park)

Owner: **jakub**. Design: Jakub's act 3 sketch (candle, lamps, bogeymen in the dark). It differs from `doc/design_jakub.md`; see the progress file's doc deviations.

## Run
Open `scenes/outside/level_dog/level_dog.tscn` and press **F6**. A/D walk · S crouch · E interact · left click: tentacle. You start at the hatch and walk **right**.
Test: `godot --headless --path . res://sandbox/jakub/dog_test/dog_selftest.tscn` (a full playthrough, 54 checks; it also prints the dark time between each pair of lamps and how far the lamp shutoff wave stays behind you).

## The rule in the park: the dark
Past the park entrance (x 2060) **darkness is the danger**, not being seen. Outside lamplight a dark meter fills: the screen darkens with a reddish heartbeat (and `shoggoth/heart_beat` plays, louder and faster as the meter fills), the camera trembles harder and harder and eyes open around you (faint, and only over the sky: `content/shaders/outside_sky_only.gdshader`, so everything in the scene stays in front of them). You walk at `FOREST_SPEED` (0.6×) in the park. After `DARK_TIME` (9 s; 12 s once Fido follows you, the way back is easier) the bogeymen eat you, and you reload at the last checkpoint. Back in the light the meter drains twice as fast.
The candle in your hand lights only you (its light has `harmless` metadata). It doesn't count as light.

## Beats (x in prototype px)

| # | Where (x) | What | How to pass |
|---|---|---|---|
| 0 | Girl's window, 530 | She plays hide and seek and mentions Fido ran into the park. | Walk past. |
| 1 | Park entrance, 1990–2060 | A burning yellow lamp, a candle and the EDGE OF TOWN sign (`TownEdge` in street.tscn, "forbidden at night") and, just before it (still safe), an **unlit practice torch** (`%Torch`, a `ParkLamp` that holds) to try lighting with the candle. | `[E] Take the candle`. Now the tentacle carries its flame (you see it ride the tip) to the park lamps; their click radius is 700. |
| 2 | Park, 2060–4400 | Park lamps (`ParkLamp`): **orange** ones (2500, 2950, 3700) burn 7 s, flicker, go out. **Yellow** ones (3320, 4300) hold. The orange one at 3980 is a **trap**: the bogeyman in the bush next to it blows it out at once (its eyes are visible). | Lamp to lamp: stand in the light, reach the next lamp, run. Skip the trap lamp, or **burn its eyes** with the candle (tentacle on the eyes): they vanish and that lamp then holds. |
| 3 | 4400 | Fido (4× his old size). | Walk up to him: he follows you. The screen shakes, more eyes open in the dark, and `SHUTOFF_DELAY` s later the park lamps start going out **for good, one every `SHUTOFF_INTERVAL` s, far end first**. Keep moving and the wave stays behind you. Until you leave the park a few eyes always watch and the screen trembles a little (`HAUNT_EYES`, `HAUNT_SHAKE`). |
| 4 | The old man's garden, 1528–1840 | Gate button on the house wall (1524), kennel (1755). The gate **starts closed**: a thin solid bar at its park end. The button swings it wide open (passable). | Back with Fido, walk into the garden and close the gate: Fido goes to his kennel, the old man asks "What's the commotion outside? Did Fido return?", comes out and gives you the plush dog (there is no doorbell). |
| 5 | Park entrance, 2010 | | Leaving the park with Fido, you leave the candle where you found it. Carry the **plush dog** to the hatch. |

**End:** deliver at the hatch (230): the plush dog (good deed, fake 1/1) or Fido himself (fake 0/1).

Checkpoints (spawns): `start`, `park`, `middle` (3320), `dog` (4300). Respawning at a park checkpoint lights its lamp, so you never start in the dark.

## Where things are
- **Town (shared by all acts), `scenes/outside/street/street.tscn`:** the garden gate, gate button, kennel, park trees, trap bush, and the 7 park lamps (`%Street.park_lamps`, `garden_gate`, `gate_button`).
- **This scene:** Fido (`%Fido`) and the old man (`animated_npc.gd`), the plush dog (`%Plush` in his hands, `%HeldPlush` in yours), the candle, the hand flame (child of the player), the trap bush's eyes, spawns, bounds.
- **Lines:** `content/dialogue/act3.json` (drafted by Claude; rewrite if the jam rules count writing).
- **Flags:** `has_candle`, `dog_found`, `gate_open`, `dog_locked`, `gave_dog`, `has_plushie`.

## Tuning (constants at the top of `level_dog.gd`)
`DARK_TIME`, `DARK_TIME_BACK`, `FOREST_SPEED`, `DARK_SHAKE`, `HAUNT_SHAKE`, `HAUNT_EYES`, `GATE_CLOSED_W`, `GATE_SWING`, `SHUTOFF_DELAY`, `SHUTOFF_INTERVAL`, `SHAKE_STRENGTH`, `SHAKE_TIME`, `FOLLOW_GAP`, `DOG_SPEED`. Lamp burn times and positions are on the `ParkLamp` instances in `street.tscn`.

## Placeholders
The candle and flames are boxes. Fido barks (a random one of `dog/dog_bark1–5`) when you find him. Finding him also plays `shoggoth/rumble` (faded after 2 s); the old man comes out with `objects/door_open`. Art: `sandbox/jakub/art_list.md`.
