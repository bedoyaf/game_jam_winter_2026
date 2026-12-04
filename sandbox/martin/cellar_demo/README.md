# cellar_demo (sandbox, throwaway)

**Owner:** martin. An atmosphere test for the 3D cellar and shoggoth scene. Martin will build the real scene by hand, so game code must not reference anything in here.

- `door_2d.tscn`: a placeholder 2D house. Walk with ←/→ and click **Enter** at the cellar door.
- `cellar_demo.tscn`: the 3D cellar. The whole room is built in code in `cellar_demo.gd`, so the scene tree is empty in the editor.

**Flow:** you spawn behind the door, go down about 10 steps, and walk toward the pit. Within `trigger_radius` the light flickers and dies, eyes appear in the pit and tentacles grow out of the floor. A dialog follows, then the **Sacrifice item** button. After you click it the light comes back and the tentacles recede. Walk back to the door and press **[E]** to load `exit_scene`.

**Controls:** WASD/arrows to move, mouse to look, Esc to free the mouse (click to capture it again), E to interact, click or Space to advance the dialog. The input actions are added at runtime when they're missing, so `project.godot` is not changed.

**Layout:** the room is centred on the origin with the floor at y = 0. The stairs leave through the middle of the north wall (−Z) and climb toward −Z up to the door. The exports are read once in `_ready()`, so change them in the Inspector and press F6 again.

**Exports (grouped in the Inspector):**
- **Room:** `room_width`, `room_depth`, `room_height`, `plank_width`
- **Stairs:** `step_count`, `step_rise`, `step_run`, `stair_width`, `landing_depth`
- **Pit:** `pit_radius`, `pit_raggedness`, `pit_depth`, `broken_plank_count`, `trigger_radius` (keep it below half of `room_depth`, or the scare starts while you're still on the stairs)
- **Chandelier:** `chandelier_drop`, `chandelier_radius`, `candle_count`, `light_color`, `light_energy`, `light_range`
- **Shoggoth:** `eye_color`, `pit_eye_count`, `floor_tentacle_count`, `pit_tentacle_count`, `floor_tentacle_length`, `pit_tentacle_length`
- **Atmosphere:** `ambient_lit`, `ambient_dark`, `fog_density`
- **Player:** `walk_speed`, `eye_height`, `mouse_sensitivity`
- **Story:** `exit_scene`, `item_name`, `lines` (the dialog)

**Placeholder visuals:** all visible geometry is made of code-built primitives (boxes, spheres, a torus). Hand-made models (planks, chandelier and so on) will replace them later.
**Signals:** `revealed`, `sacrificed(item: String)`, `exited`.
**Depends on:** `SceneManager`.
