# ParkLamp

Owner: **jakub**. Used by act 3 (`scenes/outside/level_dog/`): the park lamps you light with the candle.

A `Lamp` (Filip's prefab, `scripts/outside/lamp/`) drawn as a torch that:
- **only lights.** The tentacle lights it while `can_light` is true (the level sets that once you hold the candle), and never puts it out.
- **burns down.** Once lit it burns `burn_time` seconds, flickers for `die_time` seconds and goes out (`went_out`). `burn_time = 0` holds forever.

## Use

Instance `scenes/outside/park_lamp/park_lamp.tscn`; its origin is the flame, so place it at flame height and set `pole_height` to reach the floor (the torch sprite scales to it). It starts off unless you tick `enabled`. All park torches use 795.5 (about two thirds of the boy) at y -795.5.

| Export | Default | What |
|---|---|---|
| `burn_time` | 0 | Seconds lit before dying; 0 = holds |
| `die_time` | 2.5 | Seconds of flicker before it goes out |
| `pole_height` | 1900 | Torch length below the flame, world units (the sprite scales); the stick reaches `GROUND_SINK` (60) further, into the ground |
| Lamp / LightSource exports | | `color`, `light_range`, `energy`… |

| Signal | When |
|---|---|
| `toggled(on)` | The tentacle lit it (always `true`) |
| `went_out` | It burned down |

| Method / member | What |
|---|---|
| `can_light` | Whether the tentacle can light it now |
| `light(with_sound)` | Light it from a script (resets its timer) |
| `shorten(seconds)` | Make it die sooner, now and on later lightings |
| `die()` | Start the flicker now and go out (even a lamp that holds) |
| `is_dying()` | Flickering before going out |

Dependencies: `Lamp`, `LightSource`, `TentacleTarget`, `AudioManager`. Art: `%Bulb` (under `Flame`, drawn under the lighting so people pass in front of it; its own light makes it glow) loops `torch1–4` while lit; `%Stick` shows `torch_extenguished` while out (`content/sprites/outside/objects/outside/`).
