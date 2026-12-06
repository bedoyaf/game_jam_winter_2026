# Voice play test (jakub)

`voice_play_test.tscn` (headless): instances the basement and calls its `_speak()` with monster bubbles; checks the voice
plays, the next bubble cuts it and an unknown text stays silent. Prints `VOICE PLAY TEST DONE`.
- `voice_check.gd` (run with `--script`): every monologue bubble has a monster voice that loads.
