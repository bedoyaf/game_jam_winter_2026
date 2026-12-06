# Parallax prop

Owner: jakub. A script for a prop's root Node2D that makes it read as further back: it drifts with
the camera by `depth`, so it moves slower than the room while you walk. Children move with it.

- **Use:** set `scripts/outside/parallax_prop/parallax_prop.gd` as the script of the prop's root Node2D.
- **Export:** `depth` (0 = normal, 0.05 default, 1 = stuck to the screen). Horizontal only.
- **Behind walls:** make it a child of the opening it is seen through (a ColorRect with `clip_contents = true`), so it gets cut off at the edges instead of sliding over the wall. The act 1 radio sits in `House/KitchenDoorway`.
- **Where:** the radio in the old man's kitchen doorway (`level_book.tscn`, `House/KitchenDoorway/Radio`).
- **Note:** a TentacleTarget child moves too; with a small `depth` the prop only drifts toward the
  camera, so it never gets harder to reach.
