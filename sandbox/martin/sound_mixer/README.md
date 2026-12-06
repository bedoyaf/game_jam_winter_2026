# Sound mixer — test bench for the basement's sound channels

**Owner:** martin. Sandbox only; game code must not use it.

Every looping sound ("channel") plays at once, in sync. Each one has an on/off box and an intensity slider (0–100 %), so you can try combinations by ear for each scene or emotion.

**Use:** open `sound_mixer.tscn`, select the root `SoundMixer` node, add your loops to `channels` in the Inspector (drag `.ogg`/`.wav`/`.mp3` files from the FileSystem dock), then press F6.

**Exports:**
- `channels`: the loops, one channel each, named after the file.
- `start_volumes`: starting intensity per channel (0–1, same order). Missing ones start at 50 %.
- `fade_time`: how fast a slider change reaches its new volume, to avoid clicks.

**Buttons:** *Restart all* starts every loop from the beginning at the same moment. *All off* / *All on* tick the boxes. *Copy values* puts the mix on the clipboard and prints it, e.g. `rain 40%, drip 0%, hum 75%`; paste it into notes per emotion.

**Notes:**
- The loops are forced to loop on a copy, so the imported files aren't changed. For a clean loop point, the file itself has to loop seamlessly.
- Plays on the `SFX` bus (made by `AudioManager`), so the game's SFX volume setting applies.
- The slider is linear amplitude: 50 % is about −6 dB.

---

# Mood demo — the channels mixed per shoggoth mood

`mood_demo.tscn`: press F6. **Mood buttons** fade to that mood alone (`fade_time`, 1.5 s); **weight sliders** mix several at once; meters on the right show each channel's volume now.

The sound is an instance of the game prefab `scenes/shoggoth_sound/shoggoth_soundscape.tscn`: edit the mixes there, and the basement uses the same ones. See [scripts/shoggoth_sound/README.md](../../../scripts/shoggoth_sound/README.md) for the mixes, blending and trims.

`sounds/` keeps Martin's WAV originals; the game uses Ogg copies in `content/sfx/shoggoth/`. `whisper.wav`, `deep_breathing.wav` (quiet original) and `drone.mkv` aren't used.

`make_rumble.py` synthesises the basement's rumble loop (`content/sfx/shoggoth/rumble.ogg`); see the shoggoth sound README.
