# Lamp

Owner: **filip**

A light the tentacle can switch on/off. Extends `LightSource` (`scripts/outside/light_source.gd`), so it lights the scene through the outside lighting pass, casts SDF shadows, and has all LightSource exports (color, energy, light_range, falloff, glow...).

## Use
Instance `scenes/outside/lamp/lamp.tscn`. The scene needs the outside `Lighting` node to be visible.

| Export | Default | Meaning |
|---|---|---|
| `tentacle_usable` | true | Off = the tentacle can't switch it |
| `dust` | true | Dust motes drifting in the light while it's on; switchable at runtime. Only lit motes show |
| `dust_amount` | 40 | How many motes (read at start; 0 = never build them) |

All lamps at once: `Lamp.all_dust = false` (static, e.g. from a settings menu).

**Art** (group "Art"): set `art` (e.g. `content/sprites/outside/objects/inside_house/lamp_inside.png`) to draw it instead of the placeholder boxes. `art_bulb` = the bulb on the drawing (canvas px; the light comes from there), `art_height` = world height of the drawing, `art_flip` mirrors it, `to_floor` stretches the stem (the canvas row `art_stem_y`) down to the floor (y 0) for a floor lamp. While on, the bulb part (`art_bulb_size`) draws at full brightness. Used by the act 1 and act 4 interior lamps.
| `enabled` (LightSource) | true | On/off |

**Signal:** `toggled(on: bool)`, when the tentacle (or `toggle()`) switches it.
**Methods:** `toggle()`, `set_on(on)` (quiet, no signal).

Gameplay metadata read by `level_book.gd` (Inspector → Metadata): `room: Vector2` (x range it lights for detection), `ignores_cover: bool`.

## Dependencies
`LightSource`, `Unlit` (scripts/outside/), `TentacleTarget` (scenes/outside/tentacle/, jakub).
