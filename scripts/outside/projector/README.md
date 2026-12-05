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

Art (placeholders, swap freely; no code depends on them):
- **Projector body:** children of `Art`, drawn **facing right** (lens at `LENS` = 300, -920). `Art` is mirrored for `facing = -1`. Delete the grey `ColorRect`s and drop in a `Sprite2D`.
- **Screen:** children of `Screen/ScreenArt` (the screen's origin is on the floor under the middle of the sheet).
- **Shadow:** set `shadow_texture` (drawn facing right, stretched from the beam toward the screen, `shadow_height` tall). Empty = the code-drawn tentacle.
