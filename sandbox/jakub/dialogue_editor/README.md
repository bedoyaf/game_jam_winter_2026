# Dialogue editor (dev tool)

Two pages, one server: the 2D acts (`/`) and the basement shoggoth monologue (`/basement`).

Owner: jakub. A local web page to go through every conversation in `content/dialogue/*.json`
and add / remove / change / reorder lines. Not part of the game; nothing in the game uses it.

**Run** (from the repo root), then open http://localhost:8765:

    python sandbox/jakub/dialogue_editor/serve.py

- One tab per act file. The left list shows the beats (`_beat_N` notes) and conversation ids; tick
  **✓ reviewed** on a conversation to track your pass (stored in the browser, not the file).
- Per conversation: priority, once, ends/pauses; per line: speaker (empty = narration), text,
  extra (seconds and/or voice file, comma-separated), move up/down, insert, delete.
  The grey hint is how long the line stays on screen by default.
- **Save** (or Ctrl+S) writes the file in the same hand-written layout (tabs, one dialogue line per
  row, the file's line endings). A few compact one-liners in act4 get expanded on the first save.
- Don't rename ids: the level scripts play them by name. New ids do nothing until code plays them.
- Close Godot's script editor tab for a JSON file you edit here, or reload it, so it doesn't save over.

## Basement (the shoggoth) — http://localhost:8765/basement

Edits Martin's `content/cellar/shoggoth_monologue.tres` (the same data as the Inspector / his
`monologue_test`). Only the text properties are rewritten (meeting titles, items, bubbles, endings);
effects and everything else stay byte for byte.

- One card per meeting in game order: **before** → the hand-over (real / fake item) → **if real** and
  **if fake** side by side → **after** (the next demand). The last meeting goes to the **Endings** card.
- Each box is one bubble (Enter = line break inside it). Click a tag chip to insert `[tag]` at the
  cursor; unknown tags turn the box red.
- **Read-through** at the bottom: pick a meeting and real/fake per item, and it shows exactly the
  bubbles that play (tags stripped), including which ending you get.
- After saving, reload the `.tres` in Godot (don't let the editor save an old copy over it).

`python sandbox/jakub/dialogue_editor/serve.py --check` reports which files would change layout on save.
