# ParallaxTrees — parallax forest of hand-drawn trees (2D)

**Owner:** martin (code); tree drawings by Martin

Layers of tree silhouettes for the 2D outside scenes, either behind everything or in front of everything. Each layer repeats sideways forever, scrolls at its own speed and can be blurred on its own. Each tree picks one of the hand-drawn sprites, gets a random height and is mirrored at random. The drawing's shape (its alpha) is filled with the layer colour, and one scene-wide control can blend all layers toward a shared colour. **The outside lights never light these trees.** It's a tool script, so the trees show and update in the editor.

## Drawings

- **Format:** a PNG silhouette on a transparent background, any colour (only the shape is used). Currently `tree1-3.png` in `content/sprites/outside/objects/outside/`.
- **The base:** the bottom of the drawn shape is placed on the layer's ground line. Transparent margins in the image don't matter, because the code finds the drawn area.
- **Blur:** goes beyond the image edges, so the drawing can touch them.
- **Adding more:** add them to `textures` on the `ParallaxTrees` node (shared by all layers), or give a layer its own `textures` list.

## Tuned version for the outside scenes

`scenes/parallax_trees/parallax_trees_outside.tscn` is Martin's tuning, made in `outside.tscn` (an inherited scene of the prefab). Instance it instead of the plain prefab to get exactly this forest. Martin used it at position (2830, 383); y = 0 is the ground line.

| Layer | `color` | `scroll_scale` | `blur` | `tree_count` | `spacing_jitter` | Height |
|---|---|---|---|---|---|---|
| far | (0.2, 0.21, 0.25) | 0.5 | 225 | 55 | 1.0 | 2,700–8,000 |
| middle | (0.046, 0.046, 0.064) | 0.35 | 85 | 27 | 0.6 | 1,000–6,500 |
| near | black | 0.6 | 0 | 10 | 0.83 | 5,000–9,000 |

## Use

1. Instance `scenes/parallax_trees/parallax_trees.tscn` and put it on the ground line (y = 0 in the outside scenes). The tree bases sit at the node's y plus each layer's `base_y`.
2. Choose `placement`:
   - **BACKGROUND** in the outside scenes, with `mask_to_sky` on (the default). The trees are drawn after Filip's lighting pass, so lights don't affect them, but only where the screen showed the Sky colour (0, 0, 1/255) before lighting. Houses, lamps, people, snow and the ground stay in front. Its position in the scene tree doesn't matter.
   - **BACKGROUND** in scenes without that sky colour: turn `mask_to_sky` off, or the trees won't show at all. They're then drawn in scene-tree order, so put the node right after the sky. If the scene has lighting, they get lit with everything else.
   - **FOREGROUND:** drawn above everything, including the lighting and `Unlit` nodes, so never lit. Put the node exactly on the ground line, or the trunks will show below it.
3. Needs a `Camera2D` in the scene; `Parallax2D` follows whichever camera is active.

You can use two instances, one in the background and one in the foreground, with different layers.

## Exports — `ParallaxTrees` (`parallax_trees.gd`)

| Export | What it does |
|---|---|
| `textures: Array[Texture2D]` | The tree drawings, shared by every layer without its own list. |
| `layers: Array[ParallaxTreeLayer]` | One entry per layer, **back to front** (furthest first). |
| `placement` | `BACKGROUND` or `FOREGROUND` (see above). |
| `mask_to_sky` | Background only: draw only over the outside Sky colour, above the lighting. |
| `tint: Color`, `tint_amount: float` | Blends every layer's colour toward `tint`: 0 = own colours, 1 = everything `tint`. Instant, no rebuild. |
| `repeat_width` | World width after which each layer repeats (default 60,000). Keep it wider than a zoomed-out screen. |
| `repeat_times` | Extra copies on each side, for very zoomed-out cameras. |
| `forest_seed` | Change for a different arrangement with the same settings. |

## Exports — `ParallaxTreeLayer` (resource, `parallax_tree_layer.gd`)

- `textures`: optional drawings for this layer only; empty means use the shared set.
- `color`: the layer's single silhouette colour.
- `scroll_scale`: 1 moves with the world, 0 stays fixed on screen; smaller means further away. Keep `vertical_scroll` at 1 so trees stay on the horizon.
- `blur`: in world units; 0 = sharp.
- `base_y`, `tree_count`, `spacing_jitter`.
- **Variation:** `height_min`/`height_max` (world units), `flip_chance` (default 0.5).

Any change to a layer rebuilds its trees, in the editor too.

## Signals / public methods

None. It's purely visual.

## Notes

- **The shader:** `parallax_trees.gdshader` fills the shape, blurs it and applies the sky mask. The blur is cheap: 9 samples read from mipmaps (shrunk copies of each drawing that `parallax_trees.gd` builds once at load), each averaging a patch. It looks the same as the old 37-sample disc at about a third of the cost (tune with `BOX`, `RING_R`, `RING_W` in the shader).
- **How the sky mask works:** it reads the screen copy that Godot makes for the Lighting node (z 100). Godot reuses that one copy for the rest of the frame, so the trees (z 101) see the scene as it was before lighting. If another node earlier in the frame starts reading the screen, the mask will use that earlier copy instead.
- **Generated nodes:** the `Parallax2D` and `Sprite2D` nodes are built at runtime and not saved into the scene, so the scene file stays tiny.

**Test scene:** `sandbox/martin/parallax_test/parallax_test.tscn` (F6), with `mask_to_sky` off. The camera pans by itself; ←/→ pan manually, ↑/↓ zoom.
