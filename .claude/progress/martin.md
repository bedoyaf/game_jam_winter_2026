# martin — progress

Branch: martin

## Now
- Cellar + shoggoth ATMOSPHERE DEMO (sandbox, Martin builds the real scene by hand). Next: screen-space post-processing shaders.

## Claimed (files & scenes I'm editing — teammates don't touch)
- sandbox/martin/** (cellar_demo)
- content/models/cellar/**
- The 3D cellar / shoggoth phase of the game

## Prefabs I made (name → README)

## Done
- Branch `martin` from dev + main merged in; merged origin/dev (Jakub's docs + Filip's outside level) on 2026-12-05
- cellar_demo: room / stairs / pit / chandelier / shoggoth / atmosphere are @export params
- cellar_demo: plank model for all boards; 5 live wood styles (wood.gdshader, T)
- cellar_demo: rigged tentacle model with procedural bone motion; skin shader with 5 presets (Y); path-following emerge/retreat with variance; pit tentacles from a ring
- cellar_demo: Unity candle rebuilt in Blender (objects3d/candle.blend → content/models/cellar/candle.glb); candle clusters + chandelier candles; wind blow-out / relight; per-group calm flicker
- cellar_demo: fullscreen on start, F3 debug toggle for the shoggoth
- Waiting on: chandelier frame model

## Requests to teammates
- Someone: merge `main` into `dev` — dev is missing the "Prepare repo for Claude" commits.

## Doc deviations / open questions
- Hand-off into the basement (doc/act1_impl_jakub.md §6) still undecided. Demo uses: 2D scene calls `SceneManager.change_scene(<cellar scene>)`; cellar returns via `exit_scene` export.
- Cellar demo adds missing input actions at runtime (move_forward/back, cycle_*, debug_shoggoth); `interact` now comes from project.godot (E, W, Up), so W also advances dialog / leaves at the door.
