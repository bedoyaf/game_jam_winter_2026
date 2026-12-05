# filip — progress

Branch: filip1

## Now
- level_book (act 1) built and passing the playtest checklist in headless tests; needs a hands-on playtest

## Claimed (files & scenes I'm editing — teammates don't touch)
- scenes/outside/, scripts/outside/, content/shaders/outside_lighting.gdshader, content/shaders/snow_particle.gdshader
- scenes/outside/level_book/, scripts/outside/level_book/, scenes/outside/lamp/, scripts/outside/lamp/

## Prefabs I made (name → README)
- Lamp → scripts/outside/lamp/README.md (tentacle-switchable LightSource)

## Done
- Outside test scene: SDF soft-shadow lighting (LightSource, Unlit), particle snow, player walk/crouch
- Merged origin/jakub into filip1 (project.godot: kept both input action sets)
- level_book: act 1 street + old man's house from Jakub's prototype, real player/lights/tentacle (scripts/outside/level_book/README.md)
- project.godot: added `interact` action (E, W, Up, pad A)

## Requests to teammates
- jakub: tentacle prefab moved to scenes/outside/tentacle + scripts/outside/tentacle (by filip); fixed the 2 preload paths in your act1_proto/proto_level.gd to match.
- jakub: TentacleTarget highlight ring and Tentacle reach circle draw with fixed widths (2 / 1 px in world units); at level_book's camera zoom (0.07) they may be too thin to see. Width -1 (hairline) would fix it. Not verified yet.

## Doc deviations / open questions
- Street and house are one scene (level_book.tscn); the house interior sits to the right of the street and doors teleport. Same flow and spawns as the doc.
- Delivery to Martin's basement still ends with a message screen; the hand-off (doc §6) needs a team decision.
- "Lit" uses each light's `light_range` as the gameplay radius (the light fades to zero there visually).
