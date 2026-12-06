# Cutscenes: the film studio

Owner: **filip**. Set up in `scenes/outside/cutscenes/starting_cutscene.tscn`: actors, shots, latch tentacle and an empty 15 s `main` animation to key.

Everything is keyframed in one **AnimationPlayer** (the timeline). Pick the `Timeline` node, open the Animation panel, and key any property with the key icon in the Inspector.

## The parts

| Node | Script | What it does |
|---|---|---|
| Root | `cutscene.gd` (`Cutscene`) | Plays the timeline, darkness, fade, cinema bars, subtitles, skip, next scene |
| `Camera` | `cutscene_camera.gd` (`CutsceneCamera`) | The real camera: films the live shot, blends between shots, shakes |
| `Shots/*` | `cutscene_shot.gd` (`CutsceneShot`) | Virtual cameras. The editor draws each one's frame and name |
| Actors (`Brother`, `Sister`) | `animated_npc.gd` | Key `position` to walk them (the walk frames play by themselves while they move), and key `facing` (-1/1) to turn them |
| `LatchTentacle` | `cutscene_tentacle.gd` (on a `tentacle.tscn` instance) | The tentacle as a keyframed prop |

## Camera (shots)
- The shot with the highest `priority` is live. To cut to another shot, key its priority higher (discrete keys).
- `blend_time` is how long the camera takes to move from the old shot to the new one: 0 = hard cut. `blend_trans` and `blend_ease` set the curve.
- **Pan:** key the live shot's `position`. **Zoom:** key its `zoom` (0.2 = the gameplay camera; bigger = closer).
- **Follow:** set `follow` to an actor, with `follow_offset`. `follow_damping` > 0 makes the camera lag softly behind.
- **Shake:** a method track calling `shake(strength, seconds)` on the root.

## Root (`Cutscene`) exports
| Export | What |
|---|---|
| `timeline`, `animation`, `autoplay` | Which AnimationPlayer and animation play on start |
| `next_scene` | Where to go when the animation ends: a SceneManager name, e.g. `outside/level_book/level_book`. Empty = stay |
| `music_track` | Music (name under `content/music/`) started with the cutscene; empty = keep what plays. Endings: good = `good_ending`, neutral + bad = `creepy_music` |
| `skippable`, `skip_action` | Press E (`interact`) to skip to the end |
| Darkness: `lighting`, `ambient`, `exposure`, `sky_top`, `sky_horizon` | Darkness of the scene, written to the Lighting node, so it also shows in the editor. Key `ambient` to dim or brighten (0 = pitch black) |
| Screen: `fade`, `fade_color` | 0 = clear, 1 = covered. Key it to fade in or out |
| Screen: `letterbox`, `letterbox_size` | Cinema bars: 0 = none, 1 = in |
| `subtitle_size`, `subtitle_color` | Subtitle look |

Methods for method tracks on the root: `say(text, speaker = "", seconds = 0)` (0 = timed by length), `clear_text()`, `sfx(name)` (sounds still playing when the cutscene ends or is skipped fade out over 0.6 s), `music(name)`, `shake(strength, seconds)`, `end()`. Signal: `finished`.

## Tentacle prop (`cutscene_tentacle.gd`)
`length` (0 = in, 1 = at the goal), `goal_node` (aim at a Marker2D, e.g. `Sister/Grab`) or `goal` (an offset), `wiggle`, `thickness`. Key `carrying` on to drag `carry` (an actor) along with the tip. `editor_preview` shows it in the editor. It has the same look as the player's tentacle.

## Make a new cutscene
Duplicate `starting_cutscene.tscn`, then edit the actors, shots and the `main` animation. The `RESET` animation holds the starting values: add a key there for every property you animate, so scrubbing the timeline in the editor doesn't change the saved scene.

Dependencies: `AnimatedNPC`, `tentacle.tscn`, the outside lighting (`Lighting` node), `SceneManager`, `AudioManager`.
