# UI scripts

Owner: jakub (main menu), template (pause menu, settings panel).

## Main menu — `scenes/main_menu.tscn` + `main_menu.gd`
The project's main scene. Title "She will be ok..." over the town at night.

- **Background:** the Street prefab under the outside Lighting (same shader settings as the acts),
  a Sky rect, Snow and a fixed Camera2D framing the street lamp by the girl's house.
- **Layers, back to front:** the street, then the `UI` CanvasLayer (1, so the camera doesn't move
  it: Title and Play/Settings/Quit), the Tentacle's `TentacleLayer` (2, over the button text), the
  `ForegroundLayer` (3, follows the camera), where `_ready` moves the street's foreground bushes so
  the tentacle creeps in from behind them, and `PanelLayer` (4) with the SettingsPanel on top.
- **Buttons never act on their own.** A press (mouse, keyboard or pad) puts the Tentacle just
  off-screen (below, left or right, at random) and calls `Tentacle.reach_to()` on the button's
  `Target` child (a TentacleTarget). The action runs on the tug. Presses while it's busy are ignored.
  Clicking empty space makes the tentacle whiff toward the cursor (the prefab's own click).
- **Ambience:** `menu_music` (default `background_music`), a quiet shoggoth whisper/breath every
  `whisper_gap` seconds, and the lamp at `flicker_lamp_path` sputters every `flicker_gap` seconds.

| Export | Default | |
|---|---|---|
| `game_scene` | `""` | if set, Play goes there; else the story starts (Martin's `Story.go_to_basement()`) |
| `menu_music` | `"background_music"` (in the scene) | music under `content/music/` |
| `flicker_lamp_path` | `Street/StreetLamp` | the LightSource that sputters |
| `flicker_gap`, `whisper_gap` | `(2.5, 7)`, `(12, 25)` | random wait range, seconds |
| `tentacle_margin` | `80` | how far off-screen the tentacle starts, px |

To add a button: add a Button under `UI/Menu/Buttons` with a `Target` child (instance
`scenes/outside/tentacle/tentacle_target.tscn`, `hover_radius` 0, `show_highlight` off), then
`_bind(%YourButton, callable)` in `_ready()`.

Test: `sandbox/jakub/menu_test/menu_selftest.tscn` (headless; windowed with `-- --shot=x.png`).

## In-game menu — `scenes/ui/pause_menu.tscn` + `pause_menu.gd`
Esc toggles it (pauses the tree): **Resume**, **Settings**, **Main Menu**. It shows the mouse while open
and restores the game's mouse mode on Resume (captured in the basement). In every act level, the
basement (added in `_build_ui()`) and every cutscene (added by `cutscene.gd`). Test:
`sandbox/jakub/pause_test/pause_selftest.tscn`.
