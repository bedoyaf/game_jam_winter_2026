# filip — progress

Branch: filip1

## Now
- level_bones (act 2, now mine): NPCs set up in the editor (behaviour STAND/PATROL with Marker2D points, spots as markers, tuning exports), new Patrol NPC at the clinic; needs a hands-on playtest

## Claimed (files & scenes I'm editing — teammates don't touch)
- scenes/outside/, scripts/outside/, content/shaders/outside_lighting.gdshader, content/shaders/snow_particle.gdshader
- scenes/outside/level_book/, scripts/outside/level_book/, scenes/outside/lamp/, scripts/outside/lamp/
- scenes/outside/level_bones/, scripts/outside/level_bones/ (handed over by Jakub)
- scenes/dialogue_trigger/, scripts/dialogue_trigger/, sandbox/filip/dialogue_trigger_test/

## Prefabs I made (name → README)
- Cutscene studio → scripts/outside/cutscenes/README.md (Cutscene root, CutsceneCamera, CutsceneShot, cutscene tentacle; example scenes/outside/cutscenes/starting_cutscene.tscn)
- Lamp → scripts/outside/lamp/README.md (tentacle-switchable LightSource)
- DialogueTrigger → scripts/dialogue_trigger/README.md (place a JSON conversation in a level, walk-in or E, flags)
- RectArt → scripts/outside/rect_art/README.md (drawing over a transparent ColorRect placeholder; cover stays)

## Done
- Outside test scene: SDF soft-shadow lighting (LightSource, Unlit), particle snow, player walk/crouch
- New sprites wired in: act 2 kids (AnimatedNpc), radios in act 1 + act 2, act 4 girl, closet (Coats spot) + drawer; doctor idle (acts 1+2)
- Merged origin/jakub into filip1 (project.godot: kept both input action sets)
- level_book: act 1 street + old man's house from Jakub's prototype, real player/lights/tentacle (scripts/outside/level_book/README.md)
- project.godot: added `interact` action (E, W, Up, pad A)
- Camera: offset (0, -1620) in player.tscn + all 4 acts (ground at 80% of the screen, 20% underground); street parallax trees heights x0.6; radio red dot lights (`DotShine`, harmless): act 1 now matches act 2's small tuned glint (range scaled to the bigger radio)
- Fixed outside_lighting.gdshaderinc: `return` in fragment() broke the shader (now skips the light loop for sky)
- New art pass: snowflake particle, torches (park lamps), candle, projector, bushes/tombstones/skull/armchairs (new RectArt prefab), evil eyes, doctor walk/sit/sleep + chair
- Art pass 3: guard (act 2 Guard+Watchman), creepy dude (act 2 Patrol), dad (act 4) animated; street lamp + act 4 hanging lamps (Lamp `art_on`, `to_ceiling`); act 4 table + doll in hand; hatch (peeks open near, wide open when carrying); act 3 garden gate drawing

- Cutscene sounds: tentacle_squatch (from Downloads) on the intro grab; extra sfx tracks in intro, neutral and bad endings
- Forest pass: 2 bush layers in the street parallax (Resource_bush_far/mid), all torches 795.5 high (flame now drawn under the lighting), forest eyes sky-only + fainter (outside_sky_only.gdshader), bush/tree eyes dimmer
- Fix list: act 4 wardrobe is a standing cover (Coats rect full height, spot check no longer needs crouch); act 2 Watchman+Patrol z 3 (in front of bushes); act 3 gate collider on the drawn gate; newspaper text above the paper; street `show_hatch` (off in the intro); brother in the good ending crowd; basement_exit_cutscene.tscn (empty timeline) after meeting 1 (Story.FIRST_EXIT_CUTSCENE); shared scenes/ui/menu_theme.tres (main menu, settings, pause); pause menu Quit
- jakub: projector (act 2) shadow now uses projector_shadow.png, revealed beam→screen at half height (`shadow_scale` 0.5). street.tscn GraveWall lifted 67 (bottom on the ground line: people no longer look like they float in front of it). level_bones.gd: doctor walks the light-switch trip at 75% pace (`doctor_switch_pace`).
## Requests to teammates
- jakub: girl_selftest stands at the old front door (420*S); Martin moved the door to street.girl_door_x(), so 10 checks fail. The door works (checked).
- jakub: TentacleTarget hover = spiral_tentacle sprite (grows in, slowly spins, pale rim via content/shaders/spiral_rim.gdshader, z 101) instead of the debug ring; new exports highlight_texture/min_size/spin/tween
- jakub: level_bones guard lines wait 7 s after the skull pickup (watchman_arrives timer 7 s; patrol grumbles via `_grumble()` held by `_watchman_quiet_until`)
- martin: newspaper prefab paper drawn at half size (Lying scale 0.5, 0.2)
- martin: basement.gd mouse look skips the motion of the first frames after the mouse is captured and drops single jumps > 600 px (the view snapping round when turning)
- jakub/martin: menus now share scenes/ui/menu_theme.tres (main_menu.tscn uses it instead of its embedded theme); pause menu got Quit; story_state.next_scene() returns the exit cutscene for meeting 1; newspaper Text moved above the paper (martin); level_dog gate collider uses GATE_DRAWN_FROM/TO; level_girl _check_spot catches you behind the wardrobe standing too
- martin: basement.gd `_end_game(scene, ending)` now takes the ending explicitly (each branch passes GOOD/NEUTRAL/BAD), so each ending always plays its own cutscene; sandbox/filip/ending_test checks all three
- martin: street.tscn parallax got 2 bush layers (bush.png) between your tree layers; remove `Resource_bush_far/mid` from `layers` if unwanted
- martin/jakub: game flow wired: main_menu.tscn `game_scene` = starting_cutscene (main_menu.gd `_on_play` resets Story first), story_state.gd `ENDING_CUTSCENES` (good/neutral/bad), basement.gd `_leave` plays it after meeting 5; ending cutscenes go to main_menu; project.godot main scene = main_menu.tscn
- jakub: art pass 3 touched level_bones.tscn (Guard/Watchman/Patrol now animated_npc.gd), level_girl.tscn/.gd (Dad, hanging lamps, Table art, %Doll shown with has_doll), level_dog.gd `_set_gate` calls street `set_garden_gate_open`, outside_level.gd `_update_hatch()` (street `set_hatch`/`hatch_x`), street.tscn (HatchArt, GateArt, GatePost hidden, Fence ends 31414)
- jakub: outside_level.gd: behind cover the tentacle drops to z 1 (TENTACLE_COVER_Z), under covers like the player; back to its scene z out of cover. Act 1: garden gate shown closed + Bounds/Right moved to it (32742.5).
- jakub: act 1 house rebuilt as one room + study (see Done); level_book.gd RADIO/CHAIR/FLOOR_LAMP/SHELF/STUDY_ENTRY/WINDOW_X and the overhear trigger changed.
- jakub: old man house art moved the window + garden: level_book.gd OLD_MAN_WINDOW_X 1180->1261 (WindowMan x 22292.86), level_dog.gd GARDEN_X0 1528->1458 (new house wall); street.tscn house/fence/kennel/gate button/porch.
- jakub: dialogue.gd (yours): E now skips a timed line to the next one, with a small `(E) skip` note under it (`skip_hint` export). The press still reaches the level, so interacts work as before. Key-wait lines unchanged. README updated.
- jakub: tentacle prefab moved to scenes/outside/tentacle + scripts/outside/tentacle (by filip); fixed the 2 preload paths in your act1_proto/proto_level.gd to match.
- jakub: TentacleTarget highlight ring and Tentacle reach circle draw with fixed widths (2 / 1 px in world units); at level_book's camera zoom (0.07) they may be too thin to see. Width -1 (hairline) would fix it. Not verified yet.
- jakub: player.gd no longer rebuilds the occluder as a box from the collision shape; each animation frame's shadow outline is traced from its alpha once at load (`_trace_frames`, cached) and swapped with the sprite, mirrored for facing left. The polygon in player.tscn is only a fallback. New `casts_shadow` property; OutsideLevel turns it off while the player is in cover. **Sorry: that one-line edit is in your claimed outside_level.gd (`_process`).** Crouch walk = crouch 1,1,2,3,3,4; crouched idle = 1,5. Shadow is off whenever the player is behind cover (standing too).
- jakub (approved by Filip): street.tscn: ClinicBushes, ClinicBushes2, LookoutGraves, GraveWall got group `cover` (level_bones finds covers by group). Projector: grey boxes moved under `Art` (mirrored by `facing`, replaces the code that moved `%Lens`) and `Screen/ScreenArt`; new exports `shadow_texture`, `shadow_height`. README updated.
- jakub (approved by Filip): act 3: Buddy body_height x4; garden gate starts closed (flag `gate_closed` -> `gate_open`, so dog_selftest gate checks need updating); park_lamp hover_radius 700 + new `die()`; hand flame rides `Tentacle.tip_position()` (new); way back = shake + more eyes + lamps out for good right to left (SHUTOFF_DELAY/INTERVAL) instead of the random fast dying; street.tscn: `TownEdge` sign at x 2060·S. README updated.
- jakub (approved by Filip): act 3 round 2: closed gate is solid (StaticBody2D built from GardenGate in level_dog.gd); locking Buddy in makes the old man come out (new line `old_man_commotion` in act3.json) and hand over the plush; sign says "forbidden at night"; trial `%Torch` past the sign; park walk x0.6; DARK_TIME 9 / back 12; dark meter shakes the camera + red heartbeat.
- jakub (approved by Filip): act 3 round 3: GardenGate is now always visible in act 3 (thin bar closed, swings wide open via position/size tween); %Torch is an unlit ParkLamp before the sign; bigger TownEdge sign; haunting eyes + tremble on the way out.
- jakub: player.gd: traced shadow hugs the sprite (`shadow_grow` 0; grown = bright halo, shrunk = dark rim, checked with rendered frames), outside_lighting sets the viewport SDF to 100% (`sdf_scale`); trace copies the image (it was resizing the texture's cached Image). Buddy body_height now 516. Lamps (and ParkLamps) emit dust motes (`dust`, `dust_amount`, global `Lamp.all_dust`).
- martin: outside lighting now has an air pass (z 102, `outside_lighting_air.gdshader`, body shared in `outside_lighting.gdshaderinc`): the lights' glow over the sky is drawn after ParallaxTrees (z 101), so trees no longer cover the lamp glow. A FOREGROUND forest (z 102) would tie with it; 103 would keep it above.
- jakub: act 2 doorbell removed (street.tscn nodes + `street.doorbell`); the sleeping doctor sits in the dark and the light switch wakes him (`doctor_woken` line in act2.json replaces `doorbell`). bones_selftest step 7 uses the doorbell.
- act 1: neighbour peeks switch the house to house_lights_on + harmless window glow (street.gd `set_old_man_lights(on)`, %HouseArt, %OldManWindowLight).
- art: Lamp prefab got an "Art" group (lamp_inside on act 1 + act 4 interior lamps, floor lamps stretch to the floor; poles hidden; act 1 DeskLamp lowered onto the desk, y -1115). Street: old man house = house_lights_of (5233 wide, door kept at DOOR_X), fence art 25766-31680, kennel = dog_house, porch lamp x 23250, gate button moved to the new wall (25660).
- act 1 house: hall + living room merged into one room (WallHallLiving removed, living/study content shifted 450 px left): dark entrance corner (x < HOUSE+124) is outside the floor lamp/doctor room, radio at HOUSE+150, chair 300, lamp 340 (range 4200), study from 395; constants, NPC rooms, spawns, overhear trigger (50-120) updated; KitchenBackDoor hidden. Park trap bush hidden in acts 1+4 (street.gd `trap_bush`).
- act 2 (mine now): fleeing kids shrink with feet planted (no float), run cycle at `vanish_fps` 14, fade over the 2nd half; vanish_time 2.5 -> 1.4, new `vanish_scale`, `vanish_rise` default 0.
- jakub: act 2 way back has the guard patrolling the graveyard gate (sleeping `Guard` hides, `Watchman` node with npc_name Guard takes over, radio off; `GateBushes` cover; act2.json lines `watchman_*`).
- jakub: tentacle is now @tool with image art: Line texture (Stretch) + `tip_texture` placed on the end, live editor preview in tentacle.tscn (README "Art").
- jakub: act 3: shake toned down, doorbell removed (old man comes out on locking Buddy in), trap lamp eyes burnable (`TrapEyesTarget`, flag `trap_eyes_burnt`), candle left at the entrance on the way out; act3.json `trap_eyes_burnt`, `candle_left` (removed `old_man_nobody`).
- jakub: bones_selftest fails its first checks (light at -560·S, switch reach) and loops: its x positions predate the current street layout (switch ~-861·S). Not caused by the act 2 rework; same result with Patrol disabled.

- jakub: dialogue upgrades (speaker styles, BBCode, "advance": "key") were reverted in a708009 "original dialogue back"; still in: outside_level.gd `_build_dialogue_triggers()` wiring DialogueTrigger nodes (timed lines only).
- jakub: dog_selftest is stale: it reads `ORANGE_BURN_BACK`, which level_dog.gd no longer has (removed in 7e907fe).
- jakub + martin (asked by Filip): camera offset -1620 also in level_dog/level_girl (level_dog's shake keeps working, it reads the offset at start); ParallaxTreesOutside layer heights in street.tscn x0.6 (far 1620–4800, middle 600–3900, near 3000–5400).
- jakub (approved by Filip): act 4 attic round 2: ladder down + window refuse until `girl_found` (`_attic_exit`, new narration `talk_first` in act4.json); `Attic/Moonlight` is now a SPOT beam from the window onto the girl (rotation 58°, fog 0.3).
- jakub (approved by Filip): act 4 attic: %Girl is visible + animated by the chest from the start (idle = little_girl1–6 at 4 fps, x = attic 400 px, `active` no longer toggled, chest lid stays shut, `_chest_lid` removed); prompt "Whisper: \"I can help you win\"". girl_selftest 33/33. README updated.
- jakub (approved by Filip): level_girl.tscn art only: %Girl -> animated_npc.gd (little_girl frames), coat rail boxes hidden + closet sprite on %Coats (rect kept, alpha 0), drawer prop in the living room. Also added 2 lines to animated_npc README and the Placeholders line in level_girl README.
- jakub (asked by Filip): art pass in your prefabs/levels: ParkLamp = torch sprites (`%Stick` + animated `%Bulb`, scale from `pole_height`); projector `Art/Body` sprite replaces the box/reels/lens rects; AnimatedNpc gained `sit_frames`/`sleep_frames`/`seat_texture`/`sit_region` + `sleeping` (seat = node start x; level_bones sets `sleeping`, hides `street.bench`, new `@onready bench` in street.gd); act 3 candle + hand flame sprites, haunting/trap eyes use `evil_eyes.png`; street/act 2/act 4 props get RectArt children (rects alpha 0). READMEs updated. Perf: torch/projector/candle/skull sprites cropped (region/AtlasTexture), AnimatedNpc caches opaque rects per image (static), Snow flake = cropped ImageTexture (static).
- martin (asked by Filip): basement.gd: added `_warm_up()` (called from `_process` for the first 3 frames): draws one tiny tentacle + eye in front of the camera, the handwriting and the UI glyphs, so shaders compile and glyphs render behind the fade-in instead of freezing the build when the shoggoth emerges. No gameplay change.
- jakub + martin (asked by Filip): music: `AudioManager.play_music("background_music")` in OutsideLevel._ready (all 2D acts), `play_music("creepy_music")` in basement.gd _ready. Crossfades between them on scene change.
- jakub (asked by Filip): level_bones.tscn: Ben and Lucy back to facing -1 (backs to the player). 416669c set them to 1 with the new art, so they saw you on the crates and cinema 1 couldn't be passed. If the kid art now looks the wrong way, it needs an art-only flip (npc.gd mirrors the texture by `facing`).
- all: player.gd camera look-ahead: the Camera2D's position.x slides toward the facing side (`look_ahead` 0.12 of screen width). It moves the node, not `offset`, so level_dog's shake is unaffected.
- all: new `res://default_bus_layout.tres` (Master, Music, SFX) so the buses exist at startup; fix attempt for the silent web build (web sample playback may not see buses AudioManager creates at runtime). AudioManager._ensure_bus now finds them and does nothing.
- jakub (asked by Filip): tentacle.gd plays `shoggoth/tentacle_squatch` on each reach (new exports `sound`, `sound_db`; fades out when back in). level_dog.gd: dark-meter heartbeat sound (`shoggoth/heart_beat`, own AudioStreamPlayer, volume + pitch follow `_dark`). Both READMEs updated.
- jakub (asked by Filip): level_bones.gd radio: `objects/switch_radio` + `objects/radio_static` on the tentacle (static fades out in `_guard_sleeps`/`_exit_tree`). level_dog.gd: `_find_dog` plays a random `dog/dog_bark1–5` instead of the creak. READMEs updated.
- jakub (asked by Filip): act2.json: `guard_snore` and `doctor_snore` lines carry the voice `characters/snoring` (bark: only heard when that NPC is on screen).
- martin (asked by Filip): basement.gd: wooden footsteps while walking (`_footsteps`, export `step_length`) and `objects/door_open` in `_leave()`.
- jakub (asked by Filip): level_dog.gd: `shoggoth/rumble` (faded after 2 s) when Buddy is found; `objects/door_open` when the old man comes out.
- jakub (asked by Filip): projector.gd: `objects/projector_running` loops at the lens while on (AudioStreamPlayer2D, exports `running_sound`, `running_db`, `sound_range`); README updated.
- martin (asked by Filip): parallax_trees: cheaper blur (9 mipmap reads instead of 37; `_mipmapped()` in parallax_trees.gd builds the mipmaps). Screenshots identical within run-to-run noise; tree GPU cost about -70%. README updated.
- filip: scene_manager.gd (shared): after a scene change it stays black 3 frames + 0.1 s before fading in (hides the blink of the new scene's first frames).
- jakub (asked by Filip): Buddy renamed to Fido everywhere: node `%Fido` (level_dog.tscn, good ending crowd), dialogue ids `fido_found`, `gate_fido_home`, `old_man_fido`, `window_fido`, level_dog.gd/level_book.gd, poster, READMEs, and your dog/dialogue selftests (all pass).

## Doc deviations / open questions
- Street and house are one scene (level_book.tscn); the house interior sits to the right of the street and doors teleport. Same flow and spawns as the doc.
- Delivery to Martin's basement still ends with a message screen; the hand-off (doc §6) needs a team decision.
- "Lit" uses each light's `light_range` as the gameplay radius (the light fades to zero there visually).
