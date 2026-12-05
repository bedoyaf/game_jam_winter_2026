# Tentacle

Owner: **jakub**

The player's shadow tentacle (see `doc/design_jakub.md`). Aim with the mouse: a `TentacleTarget` within range is highlighted on hover. Clicking extends the tentacle, activates the target, then retracts. Clicking empty space whiffs toward the mouse.

Range is the only limit; there's no cooldown or energy. The planned darkness rule will go into `Tentacle.can_reach()`.

## Tentacle: `scenes/outside/tentacle/tentacle.tscn`

Instance it as a child of the player, at the point the tentacle should come out of.

| Export | Default | Meaning |
|---|---|---|
| `reach` | 160 | Max distance (px) to a target |
| `enabled` | true | When false, no highlight and clicks are ignored |
| `action` | `tentacle` | Input action that fires it (left mouse in `project.godot`) |
| `extend_time` / `retract_time` | 0.12 / 0.18 | Animation speed (s) |
| `show_reach` | false | Draw the reach circle |
| `segments`, `wave_amplitude`, `wave_speed` | | Look of the wavy line |

**Signals:** `used(target: TentacleTarget)`, `missed()`

**Methods:** `can_reach(target) -> bool`, `is_busy() -> bool`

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

`sandbox/jakub/tentacle_test.tscn`
