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
| `enabled` (LightSource) | true | On/off |

**Signal:** `toggled(on: bool)`, when the tentacle (or `toggle()`) switches it.
**Methods:** `toggle()`, `set_on(on)` (quiet, no signal).

Gameplay metadata read by `level_book.gd` (Inspector → Metadata): `room: Vector2` (x range it lights for detection), `ignores_cover: bool`.

## Dependencies
`LightSource`, `Unlit` (scripts/outside/), `TentacleTarget` (scenes/outside/tentacle/, jakub).
