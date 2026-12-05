# tentacle_selftest (jakub)

Headless check of the tentacle: it creeps out and only activates the target after the tug, disabling it mid-reach pulls it back without activating, and in level_book it is disabled while the player walks.

```
godot --headless --path . res://sandbox/jakub/tentacle_selftest/tentacle_selftest.tscn
```

Every line should print `PASS`. Run it windowed with `-- --shot=<folder>` to save 12 frames of the reach as PNGs.
