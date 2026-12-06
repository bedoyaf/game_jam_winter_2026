# Game over screens

**Owner:** martin

A black screen with a big header (e.g. **GOOD ENDING**), a short description under it, and "Press any key to continue", which leads to the main menu.

**Scenes** (`scenes/game_over/`):
- `game_over.tscn`: the template (script `game_over.gd`).
- `good_ending.tscn`, `neutral_ending.tscn`, `bad_ending.tscn`: the template with each ending's texts. Edit the texts in their Inspector. They are placeholder suggestions.

**Used by:** the basement sends each ending here (`good_ending_scene` / `neutral_ending_scene` / `bad_ending_scene` in its **Story** group). The good and neutral endings play Filip's cutscene first; its `next_scene` points here.

**Exports:**
- `title`: the header, always shown in capitals.
- `description`: multiline text under it.
- `next_scene` (`"main_menu"`): where any key leads; a `SceneManager` name or `res://` path.
- `input_delay` (1.5 s): keys are ignored this long so a held key doesn't skip the screen; the hint fades in after it.

**Signal:** `continued`, emitted when the player presses a key, before the scene changes.

**Input:** any key, mouse button or gamepad button.

**Dependencies:** `SceneManager`; fonts from `content/fonts/storybook/`.
