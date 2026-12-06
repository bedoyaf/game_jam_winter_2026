# Voice recording sheet (jakub)

- `recording_script.md`: what to record, memo by memo (full dub, two voices A/B), and how to save it.
- `lines.csv`: memo + line number -> character, dialogue id and the sound name the clip becomes (`content/sfx/<sound>.ogg`).
- `make_sheet.py`: rebuilds both from `content/dialogue/act1-4.json`, the cutscene lines (in the script) and
  `content/cellar/shoggoth_monologue.tres`. Run `python sandbox/jakub/voice/make_sheet.py .` from the repo root
  after the dialogue text changes (before recording; memo numbering may shift).
- `review_build.py` + `review_template.html`: cut recorded memos at their silences into `review/pieces/` and build
  `review/index.html`, a page to check every piece against the script (which line(s) it is, OK / junk / bad take).
  Run `python sandbox/jakub/voice/review_build.py`; edit `RECORDINGS` in it for new memos. Serve it with
  `python -m http.server 8765 --directory sandbox/jakub/voice/review` (or the `voice-review` entry in `.claude/launch.json`).
  "Copy result for Claude" gives the JSON used to name and place the final clips. `review/` has a `.gdignore`.
- `monster_fx.py`: the monster's voice effect (presets light / medium / strong: lower pitch, a quiet voice an octave
  down, a little grit, a cold echo). `python sandbox/jakub/voice/monster_fx.py compare` renders sample lines in every
  preset to `review/fx.html` (http://localhost:8765/fx.html) to pick one by ear.
- `monster_export.py`: the final monster clips. Re-cuts every reviewed piece from the memo, applies a preset (the game
  uses **strong**) and writes `content/sfx/characters/monster/<part>_<NN>.ogg` + `voices.json` (bubble text -> sound).
  `python sandbox/jakub/voice/monster_export.py preset=strong [skip=MN-3.m4a:12,...]` (skip = bad takes).
  The basement plays them in `_speak()` (`scripts/basement/basement.gd`, `# jakub`); act 3's park lines name theirs in act3.json.
- `voice_check.gd`: `godot --headless --path . --script res://sandbox/jakub/voice_test/voice_check.gd` checks every
  monologue bubble has a voice that loads.
