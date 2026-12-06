# martin — progress

Branch: martin

## Now
- Basement endings: good = retract + `good_ending`; neutral = stays, RUN + rumble, door → `neutral_ending`; bad = stays, frozen → `bad_ending`. Then Filip's cutscene (good, neutral) → game over screen (scenes/game_over/) → any key → main menu. Set next_scene in Filip's good/neutral_ending_cutscene.tscn to the game over screens (tell Filip).
- Basement sound: Martin is making looping "channels"; test bench sandbox/martin/sound_mixer/ (sliders per channel) + mood_demo.tscn; hooked into the basement (moods follow emotion tags). Rumble loop (synthesised) plays while the room shakes. TODO: fill in sound sources in content/sfx/CREDITS.md.
- 2D↔3D connected: acts deliver real/fake to the story state, the basement plays the matching meeting and leads to the next act.
- ParallaxTrees prefab done; needs adding to the outside scenes by their owners.

## Claimed (files & scenes I'm editing — teammates don't touch)
- sandbox/martin/**
- scenes/basement/, scripts/basement/, content/shaders/basement/ (the basement, promoted from the sandbox cellar demo)
- scenes/outside/poster/, scripts/outside/poster/ (Poster prefab)
- scenes/outside/newspaper/, scripts/outside/newspaper/ (Newspaper prefab), sandbox/martin/newspaper_test/
- scenes/game_over/, scripts/game_over/ (game over screens)
- scripts/story/ (story state across acts + basement)
- content/models/cellar/**, content/sprites/cellar/**, content/cellar/**
- scripts/shoggoth_sound/, scenes/shoggoth_sound/, content/sfx/shoggoth/ (shoggoth sound moods)
- scripts/shoggoth_monologue/ (monologue data + logic), sandbox/martin/monologue_test/
- scenes/parallax_trees/, scripts/parallax_trees/ (ParallaxTrees prefab), sandbox/martin/parallax_test/
- The 3D cellar / shoggoth phase of the game
- Story-dependent props: poster/newspaper `after_act` + `item_was` exports; wired the 4 nodes in level_dog/level_girl (small .tscn edits).
- Perf: outside levels ran ~8 fps (GTX 1050); cause = lighting SDF at 100%. Set `sdf_scale` default to 50% in Filip's scripts/outside/outside_lighting.gd (tell Filip).
- level_dog: Buddy sits at the kennel art (street.gd `kennel_art`, level_dog `_kennel_x()`) instead of the stale KENNEL_X constant (tell Filip/Jakub).
- level_dog: `garden_choice` lines (act3.json) when back in the garden with Buddy and the gate open (tell Jakub: his act3.json).
- street: Fence z 1 (player/Buddy walk behind it); GardenGate z 1 closed / -1 open, set in street.gd set_garden_gate_open (tell Filip).
- level_girl: front door + porch spawn follow the house drawing (rect_art `drawn_rect()`, street `girl_door_x()`); new `living` checkpoint (middle room, dark doorway); Dad view_range 6718 → 10000 so he sees across the middle room (tell Filip).
- level_dog: gate wall on the drawn post (street `garden_gate_bar_x()` via `drawn_rect()`, was ~330 off); garden ends at the gate (`_garden_x1()`), tell Jakub.
- level_dog: the tentacle grips the candle by its holder (`CANDLE_GRIP`); in hand unchanged.
- level_girl: parents only see within their own room (`npc_sees` override); fixed Dad staying blind when a lamp/TV was used during his count (`_counting`).
- player: `size` export (player.gd) scales drawing, shadow, collision; outside_level light/cover/tentacle points and held candle/plush/doll follow it (tell Filip + Jakub).
- Final build: removed basement F6 debug toggle + playtest settings; debug keys editor-only (`_debug_on()`).

## Prefabs I made (name → README)
- Basement (the 3D cellar + shoggoth) → scripts/basement/README.md
- Story state (static, no autoload): deliveries, next meeting, actions → scripts/story/README.md
- Shoggoth monologue: 5 meetings, real/fake branches, 3 endings by fake count; emotions/actions via [tag] in bubbles (Resources, edit in Inspector) → scripts/shoggoth_monologue/README.md
- ParallaxTrees: parallax forest of Martin's hand-drawn tree sprites (random size/flip), background behind everything / foreground, per-layer blur + colour, never lit by outside lights → scripts/parallax_trees/README.md (procedural generator removed: not allowed in the jam)
- Shoggoth sound: looping channels mixed by mood (asleep/awake/suspicious/pleased/anger), follows the monologue emotions → scripts/shoggoth_sound/README.md

- Game over screens: header + description exports, any key → main menu → scripts/game_over/README.md
- Poster: paper on a wooden pole, headline + details exports (MISSING DOG) → scripts/outside/poster/README.md
- Newspaper: lying sheet, E shows white text under it that fades (text, show_time exports) → scripts/outside/newspaper/README.md

## Done
- Branch `martin` from dev + main merged in; merged origin/dev (Jakub's docs + Filip's outside level) on 2026-12-05
- cellar_demo: room / stairs / pit / chandelier / shoggoth / atmosphere are @export params
- cellar_demo: plank model for all boards; 5 live wood styles (wood.gdshader, T)
- cellar_demo: rigged tentacle model with procedural bone motion; skin shader with 5 presets (Y); path-following emerge/retreat with variance; pit tentacles from a ring
- cellar_demo: Unity candle rebuilt in Blender (objects3d/candle.blend → content/models/cellar/candle.glb); candle clusters + chandelier candles; wind blow-out / relight; per-group calm flicker
- cellar_demo: fullscreen on start, F3 debug toggle for the shoggoth
- cellar_demo: handwritten shoggoth line (H, J switches lettering: script / capitals) extracted from Martin's scans; glow/halo/soft-edge shader with fade + write-in transition
- monologue_test: text-only playtest scene for the whole monologue (real/fake picks, jumps, endings)
- cellar_demo: 5 toggleable screen shaders (grade, silhouette, paint, vignette, grain) aimed at the doc's Limbo-like style; P bypasses all
- Story hand-off: Story.deliver() in each act, OutsideLevel end screen → basement, basement door → next act / main menu after the ending (2026-12-05)
- Game start in the basement (main scene + main menu Play); basement debug keys off by default, F6 toggles them (2026-12-05)
- Basement eyes: Martin's eye.glb (Eyeball + Slit) for pit and tentacle eyes; blinking removed (2026-12-05)
- Waiting on: chandelier frame model

## Requests to teammates
- **Filip: I edited your files (approved by Martin), minimal, marked `# martin`:** `outside_level.gd` preloads `Story`; the end screen now says "Press interact to go down to the basement" and interact loads the basement (was: replay the act). Each act's `_deliver()` (`level_book`, `level_bones`, `level_dog`, `level_girl`) has one line `Story.deliver(<act>, not fake)` before `_end(text)`. The placeholder delivery texts are still yours to cut/keep.
- Team: **the game now starts in the basement** (approved by Filip): `project.godot` main scene = scenes/basement/basement.tscn (was outside.tscn; use F6 to run your own scenes); main menu Play (`scripts/ui/main_menu.gd`, marked `# martin`) starts the story at meeting 1.
- Filip / Jakub: if you want the background forest, instance scenes/parallax_trees/parallax_trees.tscn behind everything in your outside/street scenes (I don't touch your scenes).
- Someone: merge `main` into `dev` — dev is missing the "Prepare repo for Claude" commits.

## Doc deviations / open questions
- Hand-off (doc/act1_impl_jakub.md §6) decided with Martin: static story state scripts/story/story_state.gd (no autoload), see its README.
- Cellar demo adds missing input actions at runtime (move_forward/back, cycle_*, debug_shoggoth); `interact` now comes from project.godot (E, W, Up), so W also advances dialog / leaves at the door.
