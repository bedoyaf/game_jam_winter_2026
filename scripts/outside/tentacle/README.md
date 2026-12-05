# Tentacle

Owner: **jakub**

The player's shadow tentacle (see `doc/design_jakub.md`). Aim with the mouse: a `TentacleTarget` within range is highlighted on hover. Clicking makes the tentacle creep out along an upward arc (slow start, a small overshoot), grab and tug the target, which activates on the tug, then whip back. Clicking empty space whiffs toward the mouse. The whole use takes about 1.5 s.

Range is the only limit; there's no cooldown or energy. The planned darkness rule will go into `Tentacle.can_reach()`.

## Tentacle: `scenes/outside/tentacle/tentacle.tscn`

Instance it as a child of the player, at the point the tentacle should come out of.

| Export | Default | Meaning |
|---|---|---|
| `reach` | 160 | Max distance (px) to a target |
| `enabled` | true | When false, no highlight, clicks are ignored, and a reach in progress pulls back without activating (level_book sets it false while the player walks) |
| `action` | `tentacle` | Input action that fires it (left mouse in `project.godot`) |
| `extend_time` / `grab_time` / `retract_time` | 0.8 / 0.3 / 0.45 | Seconds to creep out, to hold and tug (the target activates at the end), to whip back |
| `show_reach` | false | Draw the reach circle |
| `segments`, `wave_amplitude`, `wave_speed` | | Look of the wavy line |
| `arc` / `overshoot` | 0.25 / 0.06 | How much the path bows upward / pokes past the target (fractions of the distance) |

**Signals:** `used(target: TentacleTarget)`, `missed()`

**Methods:** `can_reach(target) -> bool`, `is_busy() -> bool`, `tip_position() -> Vector2` (global; the base when retracted)

## TentacleTarget: `scenes/outside/tentacle/tentacle_target.tscn`

Drop-in component. Add it as a child of anything the tentacle can use (lamp, radio, TV), then react to its signal in your prefab:

```gdscript
func _ready() -> void:
	%TentacleTarget.activated.connect(_on_tentacle_activated)
```

| Export | Default | Meaning |
|---|---|---|
| `hover_radius` | 24 | How close the mouse must be to hover it |
| `enabled` | true | Disabled targets can't be highlighted or used |
| `show_highlight` | true | Draw a ring while it's hovered |
| `highlight_color` | warm yellow | Ring colour |

**Signals:** `activated()`, `highlight_changed(is_highlighted: bool)`

**Methods:** `activate()` (normally called by the Tentacle)

The Tentacle finds targets through the `tentacle_targets` group, which they join automatically.

## Dependencies

- The `tentacle` input action in `project.godot`.

## Test

- Interactive: `sandbox/jakub/tentacle_test.tscn`
- Headless: `sandbox/jakub/tentacle_selftest/tentacle_selftest.tscn` (timing, cancel, and walking in level_book)
