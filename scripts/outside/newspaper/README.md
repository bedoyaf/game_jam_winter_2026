# Newspaper

**Owner:** martin

A yellowed sheet with **NEWS** on it, lying on the ground at an angle. Stand near it and press **E** (`interact`): `text` appears above it in white, over the player's head (same typewriter font as the poster, no background), stays `show_time` seconds, then fades. E again restarts it. The game doesn't pause.

**Use:** instance `scenes/outside/newspaper/newspaper.tscn` in an outside level. The origin is the ground under the paper. Write the text in the Inspector. Hide it (`visible = false`) until the action that should make it appear; while hidden it can't be read.

**Exports:**
- `text`: what it says, a few sentences. Wraps at 2400 world units (about half the screen at the gameplay zoom of 0.2).
- `show_time` (6 s): how long the text stays before fading. `fade_time` (1 s): how long the fade takes.
- `prompt` ("Read the newspaper"): shown as "[E] …" at the bottom of the screen in range (hidden while the text shows).
- `player`: the player node. Empty = the current scene's `%Player`, which every outside level has.
- `interact_range` (500): horizontal distance in world units.

**Appears when** (group in the Inspector): `after_act` (1 book, 2 skull, 3 dog, 4 girl; 0 = always shown) and `item_was` (REAL / FAKE). The node is hidden at start unless that act's real item / fake was the one sacrificed (`Story.brought_real`, see [scripts/story/README.md](../../story/README.md)). A level started on its own (F6) counts every item as real.

**Signal:** `read`, when the player presses E in range.

**Notes:**
- It handles E itself; it doesn't register with `OutsideLevel`'s interact list. Don't put it within reach of another interactable, or one E press may trigger both.
- The text draws at full brightness above everything in the level: it sits under an `Unlit` node (`TextUnlit`) and has an absolute `z_index` of 110, above the night lighting (100) and the foreground bushes and leaves (102). So it can be placed low, over the foreground.
- Plays `objects/book_take` when read (no paper sound yet).

**Test:** `sandbox/martin/newspaper_test/newspaper_test.tscn` (F6, gameplay zoom; A/D walk the stand-in player, E reads).

**Used in:** `level_dog` `NewspaperSkullStolen` (act 2 real) and `NewspaperSkullGivenDoctor` (act 2 fake); `level_girl` `NewspaperDogSaved` (act 3 fake).

**Dependencies:** `AudioManager`, `scripts/story/story_state.gd`; fonts in `content/fonts/storybook/` and `content/fonts/typewriter/`.
