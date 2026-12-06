# Poster

**Owner:** martin

A paper poster nailed to a small wooden pole, e.g. "MISSING DOG". Placeholder shapes (ColorRects) and typewriter fonts; swap in drawn art later.

**Use:** instance `scenes/outside/poster/poster.tscn` in an outside scene. The origin is where the pole meets the ground (the pole sinks 60 units below it). It's about 1400 units tall, a bit shorter than a street lamp. Show it after an action with `visible`. Its `z_index` is -1, so the player (z 0) walks in front of it.

**Exports** (both show live in the editor):
- `headline`: the big line at the top.
- `details`: multiline text under it, centred.

**Appears when** (group in the Inspector): `after_act` (1 book, 2 skull, 3 dog, 4 girl; 0 = always shown) and `item_was` (REAL / FAKE). The node is hidden at start unless that act's real item / fake was the one sacrificed (`Story.brought_real`, see [scripts/story/README.md](../../story/README.md)). A level started on its own (F6) counts every item as real.

No signals or methods. Dependencies: fonts in `content/fonts/typewriter/`, `scripts/story/story_state.gd`.

**Used in:** `level_girl` `PosterDogMissing` (act 3, real dog).
