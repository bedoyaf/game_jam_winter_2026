# AnimatedNpc: an NPC with sprite animation

Owner: **jakub**. Script: `animated_npc.gd`. It extends Filip's `scripts/outside/level_book/npc.gd` and doesn't change it, so the routes (`run(steps)`), sight, `room`, candle and `hidden_below` all work the same.

## Use
On an NPC node, swap the script `npc.gd` for `animated_npc.gd` and fill the **Animation** exports. Draw frames facing right; they're mirrored when `facing` < 0. You don't need to set `figure_rect`: frames that share a canvas size share one rect (the union of their opaque pixels), so they line up the way the artist drew them.

| Export | What |
|---|---|
| `idle_frames`, `idle_fps` | Loop while standing |
| `move_frames`, `move_fps` | Loop while moving (a `walk` step, or a script moving the node, e.g. Buddy following you) |
| `gait_frames` (4: a1, a2, b1, b2), `tremble_fps`, `tremble_time`, `step_time` | A shaky walk: tremble in place on a1/a2, take one step, tremble on b1/b2, step... `speed` stays the **average** speed, so routes take as long as before |
| `hurry_speed` + `hurry` (var, not exported) | While `hurry` is on, walk steps go at `hurry_speed` and the gait steps without trembling (act 1: the old man rushing from the kitchen to his study) |
| `sit_frames`, `sit_fps` | **Sitting**: loop while standing still on his seat (the x the node starts at). Front views with the chair in the drawing: drawn whole and never mirrored, placed on the same canvas as the standing frames |
| `sleep_frames`, `sleep_fps` | Instead of the sit frames while the level sets `sleeping = true` |
| `seat_texture` | The empty chair (same canvas as the sit frames), drawn on the seat while he is up. It is a sibling node, so it stays when he walks off or hides |
| `sit_region` | Part of the sit and seat images to draw (canvas px), to leave out stray specks. Empty = the whole image |
| `sit_mirror` | Mirror the sit/sleep frames and the empty seat (act 1 doctor: looks left) |
| `snow_puffs`, `step_length` | Kick a puff of snow every `step_length` world units walked, like the player's (cutscene actors) |

## Used by
- The old man in act 1 (`%StudyMan`) and act 3 (`%OldMan`): idle `right_walking1/2` tremble, gait `right_walking1–4`. The act 1 window man keeps the front-facing still (`npc.gd`).
- Buddy in act 3: idle `dog_right_sitting1/2` (tail, 3 fps), move `dog_right_running1–3` (12 fps).
- Act 2 kids (`level_bones`): idle/move = their 4 bounce frames (`child1`–`child3`), 4 fps idle.
- The girl in act 4 (`level_girl`): idle `little_girl1`, move `little_girl1–6` (10 fps).
- The doctor in act 1 (`level_book`) and act 2 (`level_bones`): idle `doctor_idle1–9` (6 fps), move `doctor_walk1–6` (9 fps), sit `doctor_sitting`, `1`, `2`, `1` (1.5 fps), sleep `doctor_sitting_sleeping`, `2` (act 2 way back), seat `chair.png`, `sit_region` (150, 450, 1100, 1650).

Public var: `sleeping` (bool). No signals or methods beyond `npc.gd`'s.
