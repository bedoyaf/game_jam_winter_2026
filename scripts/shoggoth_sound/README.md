# Shoggoth sound — looping channels mixed by mood

**Owner:** martin.

`scenes/shoggoth_sound/shoggoth_soundscape.tscn` plays all of the shoggoth's looping sounds ("channels", `content/sfx/shoggoth/*.ogg`) at once, in sync; only their volumes change. A **mood** is one volume per channel. The default mood plays on its own; other moods fade in on top by a weight (0–1).

**Edit the mixes:** open the prefab scene, select the root node, edit `default_mood` and `moods` in the Inspector. Try them by ear in `sandbox/martin/sound_mixer/mood_demo.tscn` (F6).

**Blending:** active moods are averaged by weight, and that average replaces the default by the total weight (capped at 1). Two moods at full = halfway between them; one mood at 0.5 = halfway from the default to it.

## Files
- `shoggoth_soundscape.gd`: the node. Exports: `channels` (one loop each, named after the file: `drone.ogg` → `drone`), `channel_gain_db` (level trim per channel in dB, so equal intensities sound about equally loud), `default_mood`, `moods`, `master`, `smoothing` (seconds a channel takes to follow a change), `bus` (`SFX`).
  Methods: `fade_mood(tag, weight, time)`, `set_mood_weight(tag, weight)`, `get_mood_weight(tag)`, `current_mix() -> Dictionary`, `restart()`, `channel_names()`, `channel_level(i)`.
- `shoggoth_sound_mood.gd` (`ShoggothSoundMood` resource): `tag`, `volumes` (channel name → 0–1). A channel left out keeps the default's volume.

## Moods

| channel | awake (default) | asleep (silent) | suspicious | pleased | anger |
|---|---|---|---|---|---|
| drone | 55 | 0 | 70 | 35 | 100 |
| heart_beat | 30 | 0 | 55 | 15 | 95 |
| breathing | 50 | 0 | 10 (held breath) | 75 (long sighs) | 100 |
| ooze | 45 | 0 | 15 | 60 | 80 |
| slither | 45 | 0 | 5 (it freezes) | 55 | 100 |
| whispers | 20 | 0 | 65 | 10 | 0 (drowned out) |
| whispers_slow | 10 | 0 | 50 | 0 | 35 |

Trims: drone −2, heart_beat −12, ooze +3, slither +3, whispers_slow +6 dB.

## In the basement
`scripts/basement/basement.gd` (group **Sound**: `soundscape_scene`, `sound_wake_time`, `sound_sleep_time`) instances it. **asleep** is silent: while the shoggoth is hidden (before it wakes, and after it has calmed down) it makes no sound at all, as if it didn't exist. Its sound fades in while it wakes and out again while it retreats. Every other mood follows the monologue effect with the **same tag**, at the effect's strength and fade times. To give a new emotion its own sound, add a mood with the emotion's tag.

**Rumble:** `content/sfx/shoggoth/rumble.ogg` isn't a mood channel. The basement plays it on its own player (`rumble_sound`, `rumble_volume_db`), as loud as the room shakes. It's synthesised by `sandbox/martin/sound_mixer/make_rumble.py` (brown-noise rumble, a saturated 41 Hz body, sparse rattling ticks; a seamless 16 s loop). Change the numbers there and run `python3 make_rumble.py rumble.wav`, then convert with `ffmpeg -i rumble.wav -c:a libvorbis -q:a 5 rumble.ogg`.

## Sounds
`content/sfx/shoggoth/` holds Ogg Vorbis copies (quality 5) of Martin's WAVs in `sandbox/martin/sound_mixer/sounds/`: `deep_breathing_loud.wav` → `breathing`, `whispers_better.wav` → `whispers`, `whisper_slowed.wav` → `whispers_slow`, the rest by the same name. `deep_breathing_loud.wav` is `deep_breathing.wav` raised 34 dB (the original peaks at −45 dB). Sources: `content/sfx/CREDITS.md`.

**Depends on:** nothing (uses the `SFX` bus that `AudioManager` creates, else `Master`).
