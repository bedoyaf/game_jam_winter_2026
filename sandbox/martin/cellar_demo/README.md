# cellar_demo (sandbox, throwaway)

**Owner:** martin. An atmosphere test for the 3D cellar and shoggoth scene. Martin will build the real scene by hand, so game code must not reference anything in here.

- `door_2d.tscn`: a placeholder 2D house. Walk with ←/→ and click **Enter** at the cellar door.
- `cellar_demo.tscn`: the 3D cellar. The whole room is built in code in `cellar_demo.gd`, so the scene tree is empty in the editor.

**Flow:** you spawn behind the door, go down about 10 steps, and walk toward the pit. Within `trigger_radius` the light flickers and dies, eyes appear in the pit and tentacles grow out of the floor. A dialog follows, then the **Sacrifice item** button. After you click it the light comes back and the tentacles recede. Walk back to the door and press **[E]** to load `exit_scene`.

**Controls:** WASD/arrows to move, mouse to look, Esc to free the mouse (click to capture it again), E to interact, click or Space to advance the dialog. The input actions are added at runtime when they're missing, so `project.godot` is not changed.

**Exports:** `exit_scene`, `item_name`, `trigger_radius`, `pit_radius`, `walk_speed`, `mouse_sensitivity`, `lines` (the dialog).
**Signals:** `revealed`, `sacrificed(item: String)`, `exited`.
**Depends on:** `SceneManager`.
