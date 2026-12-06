# Projector

Owner: **jakub**. Used by act 2 (`scenes/outside/level_bones/`): the kids' graveyard cinema.

A film projector on a stand that throws a beam (a spot `LightSource`) onto a screen. The tentacle can use it in two ways:
- **The box** switches it off and on (`toggled`). In act 2 the kids notice that.
- **The beam**, just in front of the lens: the tentacle reaches in and a writhing shadow grows toward the screen (`shadow_cast`). Only works while it's on.

The beam lights you like any spot light (`is_point_lit` in `OutsideLevel`). It's narrow (7°), so a crouching player under it usually stays dark.

## Use

Instance `scenes/outside/projector/projector.tscn` with its origin on the floor. Set `facing` and `throw`; the screen moves to the end of the beam (also in the editor).

| Export | Default | What |
|---|---|---|
| `facing` | -1 | 1 = beam points right, -1 = left |
| `throw` | 8000 | Lens to screen, world units |
| `shadow_time` | 2.5 | Seconds the shadow writhes |

| Signal | When |
|---|---|
| `toggled(on: bool)` | The tentacle switched it |
| `shadow_cast` | The tentacle reached into the beam while it was on |

| Method / member | What |
|---|---|
| `on` | Whether it's on (read only) |
| `set_on(value)` | Switch quietly (no signal) |
| `toggle()` | Switch with the click sound and `toggled` |
| `screen_point()` | Middle of the screen, local space |

Dependencies: `LightSource`, `TentacleTarget`, `Unlit` (the shadow draws above the lighting), `AudioManager`.

Art (swap freely; no code depends on it):
- **Projector body:** `Art/Body` (`projector.png`, flipped so the lens faces right, at `LENS` = 300, -920) on grey `Legs`/`Foot` rects. `Art` is drawn **facing right** and mirrored for `facing = -1`.
- **Beam hint:** `BeamTarget/Hint`, the spiral (`content/sprites/outside/other/spiral_projector.png`) small, at 35% opacity, on the beam's tentacle point, turning once every `HINT_SPIN_TIME` (8 s) and slowly fading in to that opacity and out again (`HINT_FADE_TIME`, 2 s each way); drawn above everything (z 103) so nothing cuts through it; shown only while the projector is on.
- **Screen:** children of `Screen/ScreenArt` (the screen's origin is on the floor under the middle of the sheet).
- **Shadow:** `shadow_texture` (default `content/sprites/outside/other/projector_shadow.png`, drawn facing right, left end at the beam) is uncovered from the beam to the screen as it grows, never squashed; `shadow_height` 0 = from the art's proportions over the full beam. Empty = the code-drawn tentacle.
- **Sound:** `running_sound` (default `objects/projector_running`) loops at the lens while it is on, at `running_db`, heard up to `sound_range` world units away (fading with distance). Empty = silent.
