# monologue_test (sandbox)

**Owner:** martin. A fast, text-only playtest of the shoggoth's monologue, with no 3D and no animations. It reads the same `content/cellar/shoggoth_monologue.tres` as the cellar, so edits there show up the next time you press F6 on `monologue_test.tscn`.

- **Main column:** the current bubble in the dialogue box, and below it **Next** (or Space, Enter, a click).
  - At a hand-over: **Sacrifice the … (real)** / **(fake)**. Your pick decides the branch and counts toward the ending.
  - After a meeting: **Continue to meeting N**. After the last one, the ending plays and shows which ending it was.
- **History:** everything read so far, with your hand-over picks. Effect tags appear as grey notes (`+anger`, `−anger`), and an unknown tag is marked `UNKNOWN EFFECT`.
- **Side panel:**
  - Buttons for meetings 1–5 (or keys 1–5) and **Restart** (R).
  - Real/fake checkboxes per item, used when you jump to a meeting. For example, to test every ending, jump to 5 with different boxes ticked.
  - The live fake count and the ending it leads to.

Script: `monologue_test.gd`; it uses `ShoggothMonologue.sequence()` / `parse_bubble()` ([scripts/shoggoth_monologue/README.md](../../../scripts/shoggoth_monologue/README.md)).
