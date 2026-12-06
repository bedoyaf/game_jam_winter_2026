# jakub — progress

Branch: jakub

Role: puzzle and sequence design + dialogue (see team table in `doc/design_jakub.md`)

## Now
- **Main menu done** (task split: Jakub = main menu + dialogues, Martin = playtesting, Filip = prologue): "She will be ok..." over the town at night (Street prefab, sputtering street lamp, snow, ambient music + quiet whispers); each button press sends the tentacle in from off-screen and the action runs on its tug. Added `Tentacle.reach_to(target)` (additive). Test: `sandbox/jakub/menu_test/`. Next: dialogues
- **Dialogue pass:** local editor for `content/dialogue/*.json`: `python sandbox/jakub/dialogue_editor/serve.py` -> http://localhost:8765 (README there); `/basement` edits the shoggoth monologue (`content/cellar/shoggoth_monologue.tres`, Martin's file: tell him before saving over his edits)
- **Basement `[slash]`** (asked by Jakub, in Martin's files, small): screen-event tag = red flash + slash sound + jolt; meeting 1 between "... A PIECE OF ME." and "NOW INSIDE YOU.". `basement.gd` (`_slash()`, `_red`), `shoggoth_monologue.gd` (`SCREEN_TAGS`, validate skips them), README; sound `content/sfx/stings/slash.ogg` (Kenney CC0). Test: `sandbox/jakub/slash_test/`
- **Act 4 (level_girl) built as grey boxes** from Jakub's act 4 sketch: hide and seek in the girl's house, Dad + Mom check every hiding spot, lamps/TV/kettle lure them, escort her from the attic to home base (she replays you 1 s behind), or out the window to the hatch. `scenes/outside/level_girl/` (README has the beats); 33-check playthrough test passes. Next: hands-on playtest of the timing, sounds (TV, kettle), art
- **Sprites wired in:** `AnimatedNpc` (npc.gd + idle/move/shaky-gait frames): the old man (act 1 study, act 3 door: tremble, step, tremble), Buddy (sitting/running), the plush dog in the old man's hands then yours (act 3). Tests pass
- Act 3 (level_dog) built from Jakub's act 3 sketch; **Filip polished it** (gate starts closed, lamps go out one by one after Buddy, no doorbell). `scenes/outside/level_dog/` (README has the beats); 54-check playthrough test passes. Next: hands-on playtest of the lamp timing, dog sounds
- Act 2 (level_bones) is now **Filip's**; its 40-check test follows his way back (lamp wakes the doctor, the guard patrols the gate) and passes
- Act 1 grey-box prototype (playable reference): `sandbox/jakub/act1_proto/` (open `street.tscn`, F6)

## Claimed (files & scenes I'm editing — teammates don't touch)
- `doc/design_jakub.md`, `doc/act1_jakub.md`, `doc/act1_impl_jakub.md`, `doc/town_jakub.svg`, `doc/act1_house_jakub.svg`
- `scenes/dialogue/`, `scripts/dialogue/`, `content/dialogue/`
- `sandbox/jakub/`
- `scenes/outside/street/`, `scripts/outside/street/` (the shared town street)
- `scenes/outside/level_dog/`, `scripts/outside/level_dog/`, `content/dialogue/act3.json` (act 3)
- `scenes/outside/park_lamp/`, `scripts/outside/park_lamp/`
- `scenes/outside/level_girl/`, `scripts/outside/level_girl/`, `content/dialogue/act4.json` (act 4)
- `scenes/outside/projector/`, `scripts/outside/projector/`, `scripts/outside/outside_level.gd`
- `scripts/outside/animated_npc/`
- `scenes/main_menu.tscn`, `scripts/ui/main_menu.gd` (main menu; keeps Martin's Play -> story start)

## Prefabs I made (name → README)
- Dialogue (bubbles/subtitles, priorities, checkpoint-safe, lines in JSON) → [scripts/dialogue/README.md](../../scripts/dialogue/README.md)
- OutsideLevel (shared stealth rules, base of every act level) → [scripts/outside/README.md](../../scripts/outside/README.md)
- Projector (beam + screen; tentacle switches it or casts a shadow) → [scripts/outside/projector/README.md](../../scripts/outside/projector/README.md)
- ParkLamp (Lamp the tentacle only lights; burns down, flickers, goes out) → [scripts/outside/park_lamp/README.md](../../scripts/outside/park_lamp/README.md)
- AnimatedNpc (npc.gd + sprite animation: idle, move, shaky gait) → [scripts/outside/animated_npc/README.md](../../scripts/outside/animated_npc/README.md)
- Street (the town, shared by every act; instance it in each act level) → [scripts/outside/street/README.md](../../scripts/outside/street/README.md)
- Tentacle + TentacleTarget, range-only prototype → [scripts/outside/tentacle/README.md](../../scripts/outside/tentacle/README.md) (Filip took over)

## Done
- Wrote `doc/design_jakub.md` (acts, puzzles, endings, team, build tasks)
- Act 1 beat-by-beat design `doc/act1_jakub.md` + layout drawings + implementation guide `doc/act1_impl_jakub.md`
- Act 1 simplified (hallway patrol cut); good deeds now start with a tentacle signal (girl's bedside lamp 3×)
- Dialogue prefab + rewritten act 1 lines (`content/dialogue/act1.json`); tests: `sandbox/jakub/dialogue_test/`
- Sound effects: 31 CC0 sounds in `content/sfx/` (sources in `content/sfx/CREDITS.md`), wired into act 1; test: `sandbox/jakub/sfx_test/`
- Fonts: IM Fell English as the project-wide font (+ typewriter fonts kept in `content/fonts/`)
- Added input action `tentacle` (left mouse) to `project.godot`; empty `doc/.gdignore`
- Act 2 grey-box level `scenes/outside/level_bones/` + Projector prefab + `OutsideLevel` base; handed to Filip

## Requests to teammates
- **Martin:** heads-up, Jakub edited the monster lines in `shoggoth_monologue.tres` (via `sandbox/jakub/dialogue_editor/`, `/basement`) and added a small `[slash]` screen tag to `basement.gd` + `shoggoth_monologue.gd` (marked `# jakub`). Merge carefully with your dialogue edits.
- **Everyone: `project.godot` now sets a project-wide font** (GUI → Theme → Custom Font = IM Fell English, `content/fonts/storybook/`). All UI text uses it; spare typewriter fonts are in `content/fonts/typewriter/`. See `content/fonts/CREDITS.md`
- **Filip: I edited your `scripts/outside/level_book/level_book.gd`** (approved by Jakub) to use the Dialogue prefab: `say(who, text)` and the subtitle label are gone; lines are ids in `content/dialogue/act1.json`; NPC `{"say": ...}` steps now take ids; `heard_talk` flag removed (dialogue `once` handles it); `_dialogue.stop()` on teleport. Behaviour otherwise unchanged.
- Filip: new act levels can use the Dialogue prefab the same way (`_build_dialogue()` in level_book.gd is the example)
- **Martin: use the Dialogue prefab for the basement** (bogeyman demand + delivery lines; they're no longer on the street). It works in 3D: `add_speaker("Bogeyman", node3d, Vector3 offset)`, or no speaker = subtitles. Put the lines in `content/dialogue/basement.json`. See `scripts/dialogue/README.md`.
- Dialogue lines can carry recorded voices (`["who", "text", "characters/old_man/act1_beat4_line1"]`); first 2 old-man lines of `overhear` are voiced. Cleanup script: `scripts/dialogue/process_voice.sh`
- **Filip: act 2 is built (Jakub took it over from you)**: `scenes/outside/level_bones/`. **Your `level_book.gd` now `extends OutsideLevel`** (`scripts/outside/outside_level.gd`, approved by Jakub): the lit/caught checks, checkpoints, triggers, interacts, teleport, freeze, HUD and debug drawing moved there unchanged; level_book keeps only act 1's beats + overrides (`_carried_item`, `_is_indoors`, `_before_teleport`, `_check_hints`), `_end(text)` replaces the end-screen lines, the window teleport passes its creak sound. `level_book_state.gd` got `level` (resets when another act starts). Act 1 tests still pass
- **Filip: the street is now its own prefab** `scenes/outside/street/street.tscn` (approved by Jakub), so every act shares one town. I moved the `Street` nodes out of `level_book.tscn` into it; level_book instances it as `%Street` and reaches `bedside`, `girl_window_light`, `porch`, `hedge` through `street.gd` (`class_name Street`). Act-1-only nodes stayed in level_book at the root: `WindowMan`, `Bounds`. Edit the town in street.tscn, not in a level; don't override its nodes in a level
- Filip: `npc.gd` export `light_position` (feet-relative, mirrored when facing left, yellow cross in the editor) sets where the NPC light sits; player.tscn got a `SnowKick` CPUParticles2D: one round puff per snow footstep from the landing foot (pool of 3 in player.gd; exports `snow_puff_ahead`, `crouch_puff` = smaller/slower puffs when crouched)
- Filip: `street_lamp.tscn` is now a Lamp (script `lamp.gd`, unique `%Bulb`, `TentacleTarget` hover 425): the tentacle switches street lamps (also in outside.tscn). `npc.gd`: the candle/vision light sits at the head (0, -0.9 × body_height) instead of held in front
- Filip: `npc.gd` got `hidden_below` (hide the part of a figure below e.g. a windowsill); WindowMan is now full size (1237.5) with only head + torso above the sill. level_book: camera zoom override removed (0.1 like outside), one `street_lamp.tscn` added between your house and the girl's house
- Filip: **tentacle reworked** (`scripts/outside/tentacle/tentacle.gd`, same API + `grab_time`, `arc`, `overshoot`): slow arcing reach, tug, then the target activates; `enabled = false` mid-reach pulls it back. level_book disables it while the player walks
- Filip: old man's window watch stops for good once you enter the house (flag `entered_house`, set in `_teleport("front")`; `_build_street` checks it instead of `book_taken`)
- Filip: dialogue no longer jumps topics: JSON `"ends"` / `"pauses"` + `_dialogue.resume(id)`; level_book resumes `overhear` after `radio_off` and after the floor lamp is relit (2 small lines)
- Filip: also in level_book.gd: bogeyman intro removed (`_after_spawn`, `intro_done`); give-book interact waits for the end of `girl_sees_book`
- Filip: **I edited your player** (approved by Jakub): `player.tscn` uses the new sprites (old `player_front_facing.png` was renamed to `_depricated`, which broke the texture); `player.gd` got idle breathing (`player_right_facing1/2`), a look-back after 6 s still (`player_looking_back_left`), an 8-frame run cycle while moving (`run_frames`, driven by distance so footsteps land on frames 1 and 5), `facing` + mirroring, and a `sprite_scale` (new art is 1600×2560). Exports under "Look". Crouch art: `crouch_frames` (walk, crouch1–5) and `crouch_breathe_frames` (still, crouch1 + 5); with crouch art the sprite is no longer squashed.
- Filip: **sounds added to your scripts** (approved by Jakub): `player.gd` footsteps by distance (`footstep_surface` "snow"/"wood", exports under "Sound") + cloth on crouch; `lamp.gd` click in `toggle()` (not in `set_on`); `level_book.gd` door/creak on teleport, caught sting, book take/give, window latch, surface set in `_spawn_at`. All non-positional `AudioManager.play_sfx`
- **Filip: act 2 is yours now** (`scenes/outside/level_bones/`, `act2.json`, `sandbox/jakub/bones_test/` keeps checking it). Act 3 touched shared code: `OutsideLevel.is_point_lit` skips lights with `harmless` metadata (the act 3 candle); `ParkLamp` extends your `Lamp`; `street.tscn` got the garden gate, kennel and park in the east (ground extended to x 5300)
- **Filip: act 1's `%StudyMan` now uses `scripts/outside/animated_npc/animated_npc.gd`** (approved by Jakub; extends your `npc.gd`, which is unchanged): the old man's walk sprites `right_walking1–4`, shaky gait (tremble, step, tremble; same average speed) and a 1↔2 tremble when idle. Only `level_book.tscn` changed (5 ext_resources + StudyMan's script/texture/frames). `%WindowMan` keeps the front-facing still
- **Filip: act 2 tuning by Jakub:** `npc.gd` `notice_time` default 0.6 → **0.1 s** (only act 2 uses it; no NPC overrides it), and the Doctor's `view_range` is 3000 in `level_bones.tscn` (he no longer sees the switch); `_relight()` blows his candle out (it caught you in the dark past the clinic on his walk back). bones_test follows all three
- **Filip: fixed a bug in your `rect_art.gd`:** mirrored copies (`flip_alternate`) were drawn one art-width to the right, outside their cover rect (the clinic bush showed a bush where there was no cover and a gap where there was). Now mirrored in place. `ClinicBushes` in street.tscn is now one bush, its cover = the drawn bush (−1023…−960)
- **Filip: act 2 kids now flee by dashing left and fading out** (Jakub's call): `vanish_time/scale/fps/rise` → `flee_speed` (7000), `flee_time`, `flee_fps`; `_walk_away`/`_set_distance` → `_run_off`. Your `sandbox/filip/art_test/art_test.gd` still checks the old shrink (lines 122–129)
- **Filip: act 2 last cinema (Jakub's design):** the graveyard wall (`GraveWall`, same cover rect, lamp 2 still lights over it) is drawn as a row of bushes; `level_bones.gd` draws the player in front of them (`FRONT_Z` 3 > their z 2) on the way there, behind them once the skull is taken, so the beam throws your shadow on the way back
- **Filip: props no longer float** (they stood on the ground's very edge): `rect_art.gd` got `sink` (default 60: art drawn 60 into the ground, cover rect unchanged; 0 on the 3 bushes lowered by hand), `park_lamp.gd` `GROUND_SINK` 60, and the candle (act 3), skull (act 2), closet and drawer (act 4) moved 60 down; `SwitchPole` now reaches the ground. People and grey boxes unchanged
- **Filip: the Dialogue prefab is back to Jakub's version** (team agreed it got worse): no E-to-skip, no `"advance": "key"`, no BBCode/`_speakers` (plain Labels again). Kept `can_play(id)` for your DialogueTrigger. Your `sandbox/filip/dialogue_trigger_test` still checks `is_waiting_for_key()` (line 43), which is gone
- Filip/Martin: decide how the delivered item / fake count reaches the basement (`doc/act1_impl_jakub.md` §6)

## Doc deviations / open questions
- **Act 2 (approved by Jakub, from his sketch), differs from doc/design_jakub.md:** no gravedigger with a lantern; instead the doctor's lamp-and-switch obstacle by the clinic, a sleeping guard (radio wakes him = caught), kids at a graveyard cinema (a lookout scared by eyes in a tree, two projector puzzles: switching one off = caught, a tentacle in the beam scares them). Item: a **skull** (not bones); fake: the doctor's plastic skull. Good deed: on the way back he sleeps in the dark; switch his lamp on to wake him (Filip replaced the doorbell). No Buddy cameo yet. The tree sits between the gravestones and the lamp (the sketch has it left of the lamp) so the tentacle can reach it
- **Act 3 (approved by Jakub, from his sketch), differs from doc/design_jakub.md:** no dog-catcher and no escort past flashlights; instead the park is dark and the dark kills (a dark meter): you light park lamps with a candle via the tentacle, orange lamps burn down, yellow ones hold, a bush bogeyman blows one out; once Buddy follows, the lamps go out one by one, far end first (Filip). Good deed: close the old man's garden gate (button on his wall) with Buddy inside: he comes out and gives you the plush dog (no doorbell, not the porch-lamp whistle)
- **Act 4 (approved by Jakub, from his sketch), differs from doc/design_jakub.md:** all inside the house (no garden search, no flashlights); you enter by the front door while Dad counts; Dad + Mom check every hiding spot on their routes; home base is the front door inside (not the porch light); she's in the attic; the alternative is out of her attic window to the hatch (coming back in the front door with her = caught). No "story boy" recognition from act 1 (acts don't share state yet)
- Good ending: how do the fakes beat the bogeyman?
- Bittersweet: sister dies / town safe, or sister saved / town destroyed?
- Slide and ladders: in or out?
