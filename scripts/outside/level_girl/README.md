# level_girl: act 4 (hide and seek in the girl's house)

Owner: **jakub**. Design: Jakub's act 4 sketch (the house cross-section with the attic). It differs from `doc/design_jakub.md`; see the progress file's doc deviations.

## Run
Open `scenes/outside/level_girl/level_girl.tscn` and press **F6**. A/D walk · S crouch · E interact · left click: tentacle. You start at the hatch; her front door is just right of it.
Test: `godot --headless --path . res://sandbox/jakub/girl_test/girl_selftest.tscn` (a full playthrough with real walking, 33 checks).

## The rule: they check every hiding spot
**Dad** (hall + living room) and **Mom** (kitchen) walk back and forth. They **look into every hiding spot on their way** (coats, sofa, armchair, table): whoever crouches in it is found. So you can't wait in a spot until they pass. You hide in a spot they've **just checked**, behind their back. You use the tentacle to make an opening:
- **Lamp off:** the room goes dark (no one sees you in the dark). That room's searcher walks to the lamp, relights it, looks around for 1.5 s and moves on.
- **TV / kettle on:** the searcher walks to it and stares at it for 3.5 s, with their back to the rest of the room.

Found, or seen in the light, means you restart: from the hall (Dad counts again), or from the nook or attic once you've reached them.

## Beats (x in prototype px from the house's left wall; the house sits at 3000)

| # | Where | What | How to pass |
|---|---|---|---|
| 1 | Street | The family plays hide and seek. | `[E] Go in the front door` (street x 420). |
| 2 | Hall, 0–480 | Dad counts at **home base** (the front door, 45–150) with his eyes covered for 4.5 s, then says home base is the front door. | Hide during the count: the sofa (560–650) is in reach. Or wait behind him and follow him. |
| 3 | Living room, 490–880 | Dad's route: home base → coats (335) → sofa (605) → armchair (780) and back. The lamp (690) is short, so the **corner by the kitchen door (850–880) stays dark**. TV at 520. | E.g. from the sofa, switch the lamp off once he has checked the coats. Slip into the dark corner while he relights it. |
| 4 | Kitchen, 890–1190 | Mom's route: the kettle end (930) → table (1005) → the lamp end (1150) and back. Kettle at 930, lamp at 1120. | Get under the table while she walks away from it. When she comes back, switch the kettle on: she passes the table and stares at the kettle. Walk behind her into the nook. |
| 5 | Nook, 1200–1290 | Dark, nobody's room. The ladder (1250). Checkpoint. | `[E] Climb up to the attic`. |
| 6 | Attic | She waits by the chest (340), visible and animated, in a moonbeam from the window (`Attic/Moonlight`, a SPOT light aimed down-left); the window is at 620. | `[E] Whisper: "I can help you win"`: she joins you (the ladder and window stay shut until you do; trying them plays `talk_first`) and **replays your moves a second behind you** (crouches where you crouched). If they see her, or find her in a spot, she's found. |

**Way back (good deed):** the same house in reverse, now for two. Kitchen: from the nook, switch the lamp (1120) off while Mom is at the far end, and cross her in the dark. Living room: wait in the dark corner. When Dad walks left past the sofa, get into it behind him. Once he has checked the coats on his way back, switch the living lamp off and let him pass you in the dark. Then run behind him to home base. **She wins** and gives you her **doll**. `[E] Leave by the front door` and deliver it at the hatch.

**The window (no good deed):** `[E] Climb out of the window` in the attic takes you, and her, to the street, a short way to the hatch. You can climb back in (`[E] Climb in her window`, street x 530). Coming in the **front door with her** gets you caught at once ("Sneaking round the front? Nice try!"), so the only way to her win is through the house.

Checkpoints (spawns): `start`, `porch`, `window_out`, `hall`, `nook`, `attic`, `attic_window`. Any spawn resets the searchers to their route starts.

## Where things are
- **Town (shared), `scenes/outside/street/street.tscn`:** the girl's house and its front door (`GirlDoor`).
- **This scene:** the house (`House`: rooms, walls with light occluders, the hiding spots `%Coats`, `%Sofa`, `%Armchair`, `%Table` as covers, lamps `%HallLamp`, `%LivingLamp`, `%KitchenLamp`, `%TVTarget`, `%KettleTarget`, the ladder), the attic (`Attic`: chest, window, moonlight), `%Dad`, `%Mom`, `%Girl` (`npc.gd`), spawns, bounds.
- **Lines:** `content/dialogue/act4.json` (drafted by Claude; rewrite if the jam rules count writing).
- **Flags:** `girl_found`, `won`, `has_doll`, `window_open`, `hint_spots`.

## Tuning (constants at the top of `level_girl.gd`)
`COUNT_TIME`, `CHECK_TIME`, `TURN_TIME`, `RELIGHT_TIME`, `LOOK_AROUND`, `LOOK_TIME`, `GIRL_DELAY`. The routes (waypoints, which spot each checks), the lamps and the lures are in `_build_searchers()`. View ranges and speeds are on `%Dad` / `%Mom`.

## Placeholders
Art in: `%Girl` (`animated_npc.gd`: idle loops `little_girl1–6` at 4 fps, hops `little_girl1–6` while moving), the closet on the `%Coats` spot (`Coats/Closet`; the coat rail boxes are hidden, the rect is still the hiding area), and a decorative drawer (`House/Drawer`) between the sofa and the living lamp. Dad, Mom, the lamps, TV, kettle and the other furniture are still boxes. There is no TV, kettle or doorbell sound yet (it uses the lamp click and a creak). Art: `sandbox/jakub/art_list.md`.
