# jakub — progress

Branch: jakub

Role: puzzle and sequence design (see team table in `doc/design_jakub.md`)

## Now
- **Act 1 design is ready to implement** → `doc/act1_impl_jakub.md` (handoff for Filip)
- Act 1 grey-box prototype (playable reference): `sandbox/jakub/act1_proto/` (open `street.tscn`, F6)
- Next: act 2 sequence (graveyard + clinic)

## Claimed (files & scenes I'm editing — teammates don't touch)
- `doc/design_jakub.md`, `doc/act1_jakub.md`, `doc/act1_impl_jakub.md`, `doc/town_jakub.svg`, `doc/act1_house_jakub.svg`
- `sandbox/jakub/`

## Prefabs I made (name → README)
- Tentacle + TentacleTarget, range-only prototype → [scripts/tentacle/README.md](../../scripts/tentacle/README.md) (Filip to take over)

## Done
- Wrote `doc/design_jakub.md` (acts, puzzles, endings, team, build tasks)
- Act 1 beat-by-beat design `doc/act1_jakub.md` + layout drawings; playtested in the prototype
- Act 1 simplified (hallway patrol cut); good deeds now start with a tentacle signal (girl's bedside lamp 3×)
- Added input action `tentacle` (left mouse) to `project.godot`
- Added empty `doc/.gdignore` so Godot doesn't import the design SVGs

## Requests to teammates
- **Filip: implement act 1 from `doc/act1_impl_jakub.md`.** It has the scenes, systems with pass/fail checks, exact layout, NPC routines, flags, all lines and a playtest checklist. Play `sandbox/jakub/act1_proto/street.tscn` for the feel. Don't reference `sandbox/` from game code.
- Filip: take over the tentacle prototype in `scenes/tentacle/` + `scripts/tentacle/` (test: `sandbox/jakub/tentacle_test.tscn`); planned darkness rule goes in `can_reach()`
- Filip/Martin: decide how the delivered item / fake count reaches the basement (`doc/act1_impl_jakub.md` §6)
- Team: `dev` is 2 commits behind `main` (missing the CLAUDE.md setup); merge `main` into `dev`

## Doc deviations / open questions
- Good ending: how do the fakes beat the bogeyman?
- Bittersweet: sister dies / town safe, or sister saved / town destroyed?
- Slide and ladders: in or out?
