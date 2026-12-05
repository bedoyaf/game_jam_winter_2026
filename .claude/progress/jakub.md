# jakub — progress

Branch: jakub

Role: puzzle and sequence design + dialogue (see team table in `doc/design_jakub.md`)

## Now
- **Dialogue system + act 1 lines** (Filip took act 2 level design): Dialogue prefab done and wired into level_book; next: playtest the new lines, then write lines for act 2
- Act 1 grey-box prototype (playable reference): `sandbox/jakub/act1_proto/` (open `street.tscn`, F6)

## Claimed (files & scenes I'm editing — teammates don't touch)
- `doc/design_jakub.md`, `doc/act1_jakub.md`, `doc/act1_impl_jakub.md`, `doc/town_jakub.svg`, `doc/act1_house_jakub.svg`
- `scenes/dialogue/`, `scripts/dialogue/`, `content/dialogue/`
- `sandbox/jakub/`

## Prefabs I made (name → README)
- Dialogue (bubbles/subtitles, priorities, checkpoint-safe, lines in JSON) → [scripts/dialogue/README.md](../../scripts/dialogue/README.md)
- Tentacle + TentacleTarget, range-only prototype → [scripts/outside/tentacle/README.md](../../scripts/outside/tentacle/README.md) (Filip took over)

## Done
- Wrote `doc/design_jakub.md` (acts, puzzles, endings, team, build tasks)
- Act 1 beat-by-beat design `doc/act1_jakub.md` + layout drawings + implementation guide `doc/act1_impl_jakub.md`
- Act 1 simplified (hallway patrol cut); good deeds now start with a tentacle signal (girl's bedside lamp 3×)
- Dialogue prefab + rewritten act 1 lines (`content/dialogue/act1.json`); tests: `sandbox/jakub/dialogue_test/`
- Added input action `tentacle` (left mouse) to `project.godot`; empty `doc/.gdignore`

## Requests to teammates
- **Filip: I edited your `scripts/outside/level_book/level_book.gd`** (approved by Jakub) to use the Dialogue prefab: `say(who, text)` and the subtitle label are gone; lines are ids in `content/dialogue/act1.json`; NPC `{"say": ...}` steps now take ids; `heard_talk` flag removed (dialogue `once` handles it); `_dialogue.stop()` on teleport. Behaviour otherwise unchanged.
- Filip: new act levels can use the Dialogue prefab the same way (`_build_dialogue()` in level_book.gd is the example)
- **Martin: use the Dialogue prefab for the basement** (bogeyman demand + delivery lines; they're no longer on the street). It works in 3D: `add_speaker("Bogeyman", node3d, Vector3 offset)`, or no speaker = subtitles. Put the lines in `content/dialogue/basement.json`. See `scripts/dialogue/README.md`.
- Filip: also in level_book.gd: bogeyman intro removed (`_after_spawn`, `intro_done`); give-book interact waits for the end of `girl_sees_book`
- Filip: **I edited your player** (approved by Jakub): `player.tscn` uses the new sprites (old `player_front_facing.png` was renamed to `_depricated`, which broke the texture); `player.gd` got idle breathing (`player_right_facing1/2`), a look-back after 6 s still (`player_looking_back_left`), `facing` + mirroring, and a `sprite_scale` (new art is 1600×2560). Exports under "Look".
- Filip/Martin: decide how the delivered item / fake count reaches the basement (`doc/act1_impl_jakub.md` §6)

## Doc deviations / open questions
- Good ending: how do the fakes beat the bogeyman?
- Bittersweet: sister dies / town safe, or sister saved / town destroyed?
- Slide and ladders: in or out?
