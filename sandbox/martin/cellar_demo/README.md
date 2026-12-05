# cellar_demo (sandbox, throwaway)

**Owner:** martin. An atmosphere test for the 3D cellar and shoggoth scene. Martin will build the real scene by hand, so game code must not reference anything in here.

- `door_2d.tscn`: a placeholder 2D house. Walk with ←/→ and click **Enter** at the cellar door.
- `cellar_demo.tscn`: the 3D cellar. The whole room is built in code in `cellar_demo.gd`, so the scene tree is empty in the editor.

**Flow:** you spawn behind the door, go down about 10 steps, and walk toward the pit. Within `trigger_radius` a gust from the pit blows the candles out, eyes appear in the pit and tentacles grow out of the floor. A dialog follows, then the **Sacrifice item** button. After you click it the candles relight and the tentacles recede. Walk back to the door and press **[E]** to load `exit_scene`.

**Controls:** WASD/arrows to move, mouse to look, Esc to free the mouse (click to capture it again), E to interact, click or Space to advance the dialog. T cycles the wood styles and Y the tentacle skins. **F3 (debug)** wakes or hides the shoggoth without the dialog; it only works while exploring. While it's shown, walking to the pit does nothing; after hiding it, walking up runs the normal sequence.

**Running it fullscreen:** a game embedded in the editor's Game tab can't go fullscreen. Run it from a terminal instead:
`/home/m/Desktop/Godot_v4.7.2-stable_linux.x86_64 --path /home/m/Desktop/game_jam_winter_2026 --scene res://sandbox/martin/cellar_demo/door_2d.tscn --fullscreen` (use `cellar_demo.tscn` to skip the 2D door). The other option is to turn off embedding in the editor's Game tab. The input actions are added at runtime when they're missing, so `project.godot` is not changed.

**Layout:** the room is centred on the origin with the floor at y = 0. The stairs leave through the middle of the north wall (−Z) and climb toward −Z up to the door. The exports are read once in `_ready()`, so change them in the Inspector and press F6 again.

**Exports (grouped in the Inspector):**
- **Room:** `room_width`, `room_depth`, `room_height`, `plank_width`
- **Stairs:** `step_count`, `step_rise`, `step_run`, `stair_width`, `landing_depth`
- **Pit:** `pit_radius`, `pit_raggedness`, `pit_depth`, `broken_plank_count`, `trigger_radius` (keep it below half of `room_depth`, or the scare starts while you're still on the stairs)
- **Chandelier:** `chandelier_drop`, `chandelier_radius`, `candle_count`, `light_color`, `light_energy`, `light_range`
- **Shoggoth:** `eye_color`, `pit_eye_count`, `floor_tentacle_count`, `pit_tentacle_count`, `floor_tentacle_length`, `pit_tentacle_length`
- **Candles:** `candle_model`, `candle_group_count`, `candles_per_group`, `candle_size`, `chandelier_candle_size`. Adjustable while running: `flame_color`, `flame_energy`, `candle_light_energy`, `candle_light_range`, `blowout_time`, `blowout_spread`
- **Tentacle motion** (all adjustable while running): `tentacle_model`, `tentacle_thickness`, `curl`, `curl_focus`, `curl_breathing`, `curl_spiral`, `wave`, `wave_speed`, `waves_along`, `twist_speed`, `lean`, `reach`, `variance`, `retreat_time`, `retreat_spread`, `retreat_thrash`, `retreat_stutter`, `retreat_freeze`. `pit_tentacle_ring` is read at start.
- **Tentacle skin** (adjustable while running; **Y** in game cycles the styles): `tentacle_style` (Slimy black, Pale flesh, Oily, Bruised, Bioluminescent) copies a preset into `skin_base_color`, `skin_tip_color`, `skin_roughness`, `skin_specular`, `skin_metallic`, `skin_wetness`, `skin_rim`, `skin_rim_tint`, `skin_backlight`, `skin_pattern_color`, `skin_pattern_strength`, `skin_pattern_scale`, `skin_pattern_veins`, `skin_bump`, `skin_glow_color` and `skin_glow`. Fine-tune from there.
- **Atmosphere:** `ambient_lit`, `ambient_dark`, `fog_density`
- **Player:** `walk_speed`, `eye_height`, `mouse_sensitivity`
- **Story:** `exit_scene`, `item_name`, `lines` (the dialog)

- **Look:** `wood_style` (Old oak, Fresh pine, Dark walnut, Weathered grey, Damp rot) and `plank_model`.

**Wood styles:** all wood uses `wood.gdshader`. It draws procedural rings and grain in "plank space", so stretched planks keep their grain along their length. You can change `wood_style` while the game runs: press **T** in game, or edit it on the running node in the Remote scene tree. Each style's colours live in `WOOD_STYLES` in the script.

**Models:** `plank_model` (default `res://content/models/cellar/plank.glb`) is resized to a 1 m unit plank, with its longest side as the length and its thinnest as the thickness. It's then stretched over the floor, walls, ceiling, stair treads, landing, door and broken planks. Leave it empty to use boxes. The `.glb` is exported from Martin's `objects3d/plank.blend`. That folder has a `.gdignore` because Godot can't import `.blend` files without a Blender path set.

**Tentacles:** `tentacle_model` (default `res://content/models/cellar/tentacle.glb`) is Martin's rigged tentacle: one bone chain, straight along +Y, base at the origin. Each tentacle is an instance of it. Code sets every bone's rotation each frame: a curl weighted toward the tip, two waves travelling up the tentacle, and a slowly rotating bend direction that turns the curl into a 3D spiral. The first bone also leans and reaches toward the player. Length comes from bone spacing and thickness from a uniform scale. Tentacles grow and retract along their own path, like a rope pulled through a hole. The hidden part of the body runs straight below the hole, and each bone takes the bend of the point on the path it now sits on. The bend pattern therefore slides toward the tip, and the tip retraces the body's curve; bend is defined per unit of length, so it survives the bones getting shorter toward the tip. Measured with the shape frozen, the tip stays within 4–14 cm of the original curve on 5–6 m tentacles. After the sacrifice each tentacle is pulled back on its own schedule, writhing harder during the pull. `retreat_freeze` calms the writhing so the tip traces a cleaner path. Most start slowly and are then yanked; some tug, slip back out, then vanish. Pit tentacles start on a wide ring (`pit_tentacle_ring`), so they don't seem to come from one point. Eyes follow a bone at about 72% of the length. The skin is `tentacle_skin.gdshader`; the script bakes a UV2 coordinate (along, around) from the rest pose, so colour gradients and patterns stay on the skin while it bends. Wetness (clearcoat) and backlight may not show in the web build's Compatibility renderer.

**Candles:** `candle_model` (default `res://content/models/cellar/candle.glb`, built from Martin's Unity jam candle; the source is `objects3d/candle.blend`) is a 13 cm chamberstick. Its wax glows at the top through a gradient emission map, and a flat "Flame" quad sits on the wick. In game the flame uses `candle_flame.gdshader`: it turns to face the camera, sways, and adds a soft glow. The candles stand in clusters, mostly along the walls and sometimes on the pit's rim, plus a few on the landing and on the chandelier ring. Each cluster shares one light, which keeps the web build under its limit of about 8 lights per object. The scare is a gust from the pit: the chandelier gutters first, then the wave rolls outward. Each candle flickers hard while keeping a faint glow, then goes out. After the sacrifice they catch again in the same order. No sounds.

**Placeholder visuals:** beams, posts, crates, barrels, the chandelier frame and the eyes are still code-built primitives.
**Signals:** `revealed`, `sacrificed(item: String)`, `exited`.
**Depends on:** `SceneManager`.
