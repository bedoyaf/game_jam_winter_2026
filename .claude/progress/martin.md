# martin — progress

Branch: martin

## Now
- Cellar + shoggoth ATMOSPHERE DEMO (throwaway, in sandbox). Martin will build the real scene by hand.

## Claimed (files & scenes I'm editing — teammates don't touch)
- sandbox/martin/** (cellar_demo)
- The 3D cellar / shoggoth phase of the game

## Prefabs I made (name → README)

## Done
- Created branch `martin` from dev, merged main into it (dev was missing the .claude/ setup commits)

- cellar_demo: room / stairs / pit / chandelier / shoggoth / atmosphere are @export params
- cellar_demo: plank model (content/models/cellar/plank.glb) used for all boards; 5 live-switchable wood styles (wood.gdshader, T key)
- cellar_demo: rigged tentacle model (content/models/cellar/tentacle.glb) with procedural bone motion, live-tunable exports
- Waiting on: chandelier model

## Requests to teammates
- Someone: merge `main` into `dev` — dev is missing the "Prepare repo for Claude" commits.

## Doc deviations / open questions
- `doc/` doesn't exist yet. 2D→3D interface used in the demo: 2D scene calls `SceneManager.change_scene(<cellar scene>)`; cellar returns via `exit_scene` export.
- Cellar demo registers its own input actions at runtime (move_*, interact) instead of project.godot.
