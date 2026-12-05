# filip — progress

Branch: filip1

## Now
- level_bones (act 2, now mine): NPCs set up in the editor (behaviour STAND/PATROL with Marker2D points, spots as markers, tuning exports), new Patrol NPC at the clinic; needs a hands-on playtest

## Claimed (files & scenes I'm editing — teammates don't touch)
- scenes/outside/, scripts/outside/, content/shaders/outside_lighting.gdshader, content/shaders/snow_particle.gdshader
- scenes/outside/level_book/, scripts/outside/level_book/, scenes/outside/lamp/, scripts/outside/lamp/
- scenes/outside/level_bones/, scripts/outside/level_bones/ (handed over by Jakub)

## Prefabs I made (name → README)
- Lamp → scripts/outside/lamp/README.md (tentacle-switchable LightSource)

## Done
- Outside test scene: SDF soft-shadow lighting (LightSource, Unlit), particle snow, player walk/crouch
- New sprites wired in: act 2 kids (AnimatedNpc), radios in act 1 + act 2, act 4 girl, closet (Coats spot) + drawer; doctor idle (acts 1+2)
- Merged origin/jakub into filip1 (project.godot: kept both input action sets)
- level_book: act 1 street + old man's house from Jakub's prototype, real player/lights/tentacle (scripts/outside/level_book/README.md)
- project.godot: added `interact` action (E, W, Up, pad A)

## Requests to teammates
- jakub: tentacle prefab moved to scenes/outside/tentacle + scripts/outside/tentacle (by filip); fixed the 2 preload paths in your act1_proto/proto_level.gd to match.
- jakub: TentacleTarget highlight ring and Tentacle reach circle draw with fixed widths (2 / 1 px in world units); at level_book's camera zoom (0.07) they may be too thin to see. Width -1 (hairline) would fix it. Not verified yet.
- jakub: player.gd no longer rebuilds the occluder as a box from the collision shape; each animation frame's shadow outline is traced from its alpha once at load (`_trace_frames`, cached) and swapped with the sprite, mirrored for facing left. The polygon in player.tscn is only a fallback. New `casts_shadow` property; OutsideLevel turns it off while the player is in cover. **Sorry: that one-line edit is in your claimed outside_level.gd (`_process`).** Crouch walk = crouch 1,1,2,3,3,4; crouched idle = 1,5. Shadow is off whenever the player is behind cover (standing too).
- jakub (approved by Filip): street.tscn: ClinicBushes, ClinicBushes2, LookoutGraves, GraveWall got group `cover` (level_bones finds covers by group). Projector: grey boxes moved under `Art` (mirrored by `facing`, replaces the code that moved `%Lens`) and `Screen/ScreenArt`; new exports `shadow_texture`, `shadow_height`. README updated.
- jakub (approved by Filip): act 3: Buddy body_height x4; garden gate starts closed (flag `gate_closed` -> `gate_open`, so dog_selftest gate checks need updating); park_lamp hover_radius 700 + new `die()`; hand flame rides `Tentacle.tip_position()` (new); way back = shake + more eyes + lamps out for good right to left (SHUTOFF_DELAY/INTERVAL) instead of the random fast dying; street.tscn: `TownEdge` sign at x 2060·S. README updated.
- jakub (approved by Filip): act 3 round 2: closed gate is solid (StaticBody2D built from GardenGate in level_dog.gd); locking Buddy in makes the old man come out (new line `old_man_commotion` in act3.json) and hand over the plush; sign says "forbidden at night"; trial `%Torch` past the sign; park walk x0.6; DARK_TIME 9 / back 12; dark meter shakes the camera + red heartbeat.
- jakub (approved by Filip): act 3 round 3: GardenGate is now always visible in act 3 (thin bar closed, swings wide open via position/size tween); %Torch is an unlit ParkLamp before the sign; bigger TownEdge sign; haunting eyes + tremble on the way out.
- jakub: player.gd: traced shadow hugs the sprite (`shadow_grow` 0; grown = bright halo, shrunk = dark rim, checked with rendered frames), outside_lighting sets the viewport SDF to 100% (`sdf_scale`); trace copies the image (it was resizing the texture's cached Image). Buddy body_height now 516. Lamps (and ParkLamps) emit dust motes (`dust`, `dust_amount`, global `Lamp.all_dust`).
- jakub: bones_selftest fails its first checks (light at -560·S, switch reach) and loops: its x positions predate the current street layout (switch ~-861·S). Not caused by the act 2 rework; same result with Patrol disabled.

- jakub (approved by Filip): level_girl.tscn art only: %Girl -> animated_npc.gd (little_girl frames), coat rail boxes hidden + closet sprite on %Coats (rect kept, alpha 0), drawer prop in the living room. Also added 2 lines to animated_npc README and the Placeholders line in level_girl README.

## Doc deviations / open questions
- Street and house are one scene (level_book.tscn); the house interior sits to the right of the street and doors teleport. Same flow and spawns as the doc.
- Delivery to Martin's basement still ends with a message screen; the hand-off (doc §6) needs a team decision.
- "Lit" uses each light's `light_range` as the gameplay radius (the light fades to zero there visually).
