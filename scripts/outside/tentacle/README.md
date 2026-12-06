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
| `sound` / `sound_db` | `"shoggoth/tentacle_squatch"` / -4 | Sound (via AudioManager) when it shoots out; faded out once it's back in. Empty = silent |
| `show_reach` | false | Draw the reach circle |
| `body` | empty | The player's `Sprite2D`: the tentacle is hidden where it overlaps it, so it comes out from behind the body (`content/shaders/tentacle_behind_body.gdshader`). The acts set it to `../Sprite2D` |
| `segments`, `wave_amplitude`, `wave_speed` | | Look of the wavy line |
| `arc` / `overshoot` | 0.25 / 0.06 | How much the path bows upward / pokes past the target (fractions of the distance) |
| `body_texture` | none | The body strip (base left, end right), stretched along the tentacle in its own colours; empty = plain black line |
| `tip_texture` | none | The tentacle's end, drawn pointing right; its left-middle sits on the end of the line and turns with it |
| `tip_size` | 1.0 | Tip height as a multiple of `Line`'s Width (levels set Width, so the tip scales with them) |
| `tip_overlap` | 0 | Tip image pixels that slide back over the body to hide the seam |
| `editor_preview` | false | Show a sample tentacle in the editor (always shown while `tentacle.tscn` itself is open); `preview_goal` = where it reaches, as a fraction of `reach` |

**Art (two images, in `content/sprites/outside/tentacle/`):**
1. **Body:** one horizontal strip, base on the left, end on the right, transparent background (e.g. 1024×128). Open `tentacle.tscn`, select the `Tentacle` root, and drag it into **Art → Body Texture**: it is stretched along the whole tentacle at any length, in its own colours. Thickness is `Line`'s **Width**; flatten `Line`'s **Width Curve** if the drawing tapers by itself.
2. **Tip:** pointing right, transparent background. Drag it into **Art → Tip Texture**, then tune `tip_size` / `tip_overlap`.

The editor preview wiggles live, so you can adjust while watching. Each level only overrides `Line`'s Width (and `reach`, `wave_amplitude`), so the art set in `tentacle.tscn` shows in every level.

**Signals:** `used(target: TentacleTarget)`, `missed()`

**Methods:** `can_reach(target) -> bool`, `is_busy() -> bool`, `tip_position() -> Vector2` (global; the base when retracted), `reach_to(target) -> bool` (scripted use, e.g. the main menu: reaches and tugs `target` ignoring the mouse and `reach`; false while busy or disabled)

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
