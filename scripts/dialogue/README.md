# Dialogue

**Owner:** jakub. Plays conversations from a JSON file, **one at a time**: as a speech bubble over the speaker when they're visible on screen, otherwise as a subtitle at the bottom (off-screen voices, people behind walls, narration).

## Use it

```gdscript
var dialogue: Dialogue = preload("res://scenes/dialogue/dialogue.tscn").instantiate()
dialogue.lines_file = "res://content/dialogue/act1.json"
add_child(dialogue)
dialogue.memory = State.flags            # your checkpointed save dictionary (optional)
dialogue.add_speaker("Doctor", $Doctor, Vector2(0, -900))  # bubble anchor, node-local units
dialogue.play("overhear")
```

- **3D scenes** (e.g. the basement) work the same way: `add_speaker("Bogeyman", $Bogeyman, Vector3(0, 2.2, 0))` puts the bubble over a `Node3D`, seen by the current `Camera3D` (offset in world units). A speaker that's behind the camera, off screen, or not registered at all gets a subtitle.
- **Scene:** `scenes/dialogue/dialogue.tscn` (a CanvasLayer with `%Bubble` and `%Subtitle` RichTextLabels, BBCode on; restyle them in the editor: font sizes, colours, outline and the italic/bold fonts are theme overrides).
- **Test:** `sandbox/jakub/dialogue_test/dialogue_test.tscn` (F6; keys in the on-screen help). Headless logic test: `dialogue_selftest.tscn`.

## Rules

| Priority | When something else is playing | When it gets cut |
|---|---|---|
| `bark` | Dropped. Also dropped if its speaker isn't on screen. | Gone |
| `talk` (default) | Cuts a bark; waits behind a talk or event | Resumes from the line it was on |
| `event` | Cuts anything immediately | Gone |

- **`"once": true`:** plays to the end only once. "Heard" is written to `memory` only when the **last line finishes**, so a conversation cut off by getting caught plays again.
- **Checkpoints:** while a `once` talk plays, its current line is stored in `memory["dialogue_resume"]`. If `memory` is your checkpointed flags, a checkpoint saved mid-conversation resumes it from that line after a reload.
- **`stop()`** cuts everything (use it when teleporting to another area).
- **One topic at a time per character.** A cut talk normally resumes right after the event. When that would make a character jump between topics, say so in the JSON of the conversation that cuts in:
  - `"ends": [ids]`: when this starts, those stop for good (playing, queued or paused). A `once` one counts as heard, so it never plays again. Example: `book_missed` ends `overhear` (the old man leaves for the study); `flicker_1` ends `girl_awake` (no more sheep once she noticed you).
  - `"pauses": [ids]`: when this starts, those wait at their current line until the game calls `resume(id)`; then they play after whatever is playing or queued. Example: `radio` pauses `overhear`; level_book calls `resume("overhear")` after `radio_off`, when the doctor is back.

## JSON format (`content/dialogue/<act>.json`)

```json
{
  "_comment": "keys starting with _ are ignored",
  "overhear": {
    "priority": "talk",
    "once": true,
    "ends": [],
    "pauses": [],
    "lines": [
      ["Old man", "Twelve years he slept at my feet."],
      ["Doctor", "He'll come home, Walter.", 2.5],
      ["", "(Narration has no speaker and always shows as a subtitle.)"]
    ]
  }
}
```

**Writing your own:** add a conversation to the JSON, then place it in a level with a **DialogueTrigger** (`scripts/dialogue_trigger/README.md`, no code), or call `play(id)` from a level script.

**Speaker styles:** an optional `"_speakers"` block gives each speaker a text `color` and/or font `size` (px), in bubbles and subtitles. `""` styles narration:
```json
"_speakers": {"Girl": {"color": "#ffb0c0"}, "Dad": {"color": "#a0c8ff", "size": 34}, "": {"color": "#c8c8c8"}}
```

**Formatting inside a line (BBCode):** `[i]italic[/i]`, `[b]bold[/b]`, `[color=#ff6060]red[/color]`, `[font_size=40]big[/font_size]`, `[shake]…[/shake]`, `[wave]…[/wave]`. A literal `[` is written `[lb]`. Tags don't count toward the reading time.

**Press to continue:** `"advance": "key"` on a conversation makes each line wait for E (the `continue_action` export) instead of a timer, with a small `(E)` hint. That E press goes only to the dialogue, not to the level's interacts. A line with explicit seconds still advances on its own. Keep stealth-time lines (barks, events while NPCs move) timed: a key line waits for as long as the player doesn't press E.

**Skip:** pressing E on a timed line jumps to the next line (a small `(E) skip` note sits under it, the `skip_hint` export; empty = no note). That press also still reaches the level, so E next to a door skips the chatter and opens the door.

A line is `[who, text]`, optionally followed by a number (seconds on screen) and/or a string (a recorded voice):
`["Old man", "Twelve years he slept at my feet.", "characters/old_man/act1_beat4_line1"]`.
Without seconds, a line stays `max(1.6, 0.9 + 0.055 × characters)` seconds (exports on the node).

**Voices** are names under `content/sfx/` (no extension), played with `AudioManager.play_sfx` (SFX bus, no pitch variation). A voiced line stays up at least as long as its recording plus `voice_tail`, and the recording stops when the line is cut (event, `ends`, `pauses`, `stop()`). Put recordings in `content/sfx/characters/<who>/<act>_<beat>_line<N>.ogg`. Phone recordings: see "Recording voices" below.

## API

| | |
|---|---|
| `@export lines_file` | JSON loaded in `_ready` |
| `@export base_line_time, seconds_per_char, min_line_time, gap, on_screen_margin, max_bubble_width` | Timing and layout |
| `@export voice_db, voice_tail` | Voice volume (dB) and seconds a voiced line stays up after the recording |
| `@export continue_action, continue_hint` | Input action and BBCode hint for `"advance": "key"` lines |
| `@export skip_hint` | BBCode note under timed lines; `continue_action` skips to the next line |
| `can_play(id)`, `is_waiting_for_key()` | Queries: id exists and isn't a heard `once`; current line waits for the key |
| `var memory: Dictionary` | Where `once` / resume state is kept. Setting it resumes a cut-off talk. |
| `load_file(path)` | Replace all conversations |
| `add_speaker(who, node, offset)` | Bubble anchor for a speaker name: a `Node2D` (Vector2 local offset) or a `Node3D` (Vector3 world offset). Several nodes allowed; the first visible on-screen one wins |
| `play(id) -> bool` | Play by id; false if dropped |
| `resume(id)` | Continue a conversation held by another one's `"pauses"` |
| `stop()` | Cut everything |
| `has_heard(id)`, `is_playing(id = "")` | Queries |
| `signal line_started(id, index, who, text)`, `finished(id)`, `interrupted(id)` | |

**Depends on:** nothing (no autoloads).

## Recording voices

Record on a phone in a quiet room, about a hand's width from the mouth, one line per file. Then convert and clean it up with ffmpeg
(trim silence, mono, rumble cut, a little warmth and presence, de-ess, gentle compression, a very small room tail, loudness -18 LUFS):

```
bash scripts/dialogue/process_voice.sh in.m4a content/sfx/characters/old_man/act1_beat4_line1.ogg
```

**Old man** (used for his act 1 lines): 2 semitones lower, 5% slower, a slight shake:

```
VOICE_FX="rubberband=pitch=0.891:tempo=0.95:formant=preserved:pitchq=quality,tremolo=f=5:d=0.08"   bash scripts/dialogue/process_voice.sh in.m4a content/sfx/characters/old_man/<name>.ogg
```

Open Godot once so it imports the `.ogg`, then add the name to the line in the JSON.
