# RectArt: a drawing over a ColorRect placeholder

Owner: **filip**. Script: `rect_art.gd` (`class_name RectArt`, `@tool`, so it shows in the editor).

Puts art on a placeholder rect without changing what the rect does (cover group, size, script references).

## Use
1. Make the placeholder `ColorRect` transparent (color alpha 0). It keeps its size, groups and role.
2. Add a `Node2D` child with `rect_art.gd` and set `texture`.

The drawn part of the texture (its opaque pixels, so a big empty canvas is fine) is scaled to the rect's height, keeping its shape. It stands on the rect's bottom edge and repeats across the width until the rect is covered. Resize the rect and the art follows.

| Export | Default | What |
|---|---|---|
| `texture` | none | The drawing |
| `height_scale` | 1.0 | Art height relative to the rect (1.4 = taller than the rect) |
| `sink` | 60 | World units the art goes below the rect's bottom, so it stands in the ground (on the very edge it looks like it floats). The rect doesn't move. 0 for rects already lowered by hand (`ClinicBushes`, `ClinicBushes2`, `GraveWall`) |
| `repeat` | true | Off = one copy, centred (an armchair) |
| `flip_alternate` | true | Mirror every other copy, so a row doesn't look copy-pasted |
| `region` | empty | Part of the texture to draw (canvas px); empty = its non-transparent part. Give state drawings (hatch closed/open) the same region so they line up when swapped |
| `align` | 0.5 | Where a single copy sits across the rect: 0 left, 0.5 centre, 1 right |

No signals or methods. No dependencies.

## Used by
- `street.tscn`: `OldManHouse` (house_lights_of, one copy), `Fence` (fence, no mirroring), `Kennel` (dog_house), `ClinicBushes`, `ClinicBushes2`, `Park/TrapBush` (bush), `Gravestone1–6` (tombstone, ×1.4), `LookoutGraves` (tombstone), `Bench` (chair, ×1.9; act 2 hides it, the doctor brings his own).
- Act 2 `GateBushes` (bush). Act 4 `House/Armchair` (chair, ×1.65, the hiding spot).
