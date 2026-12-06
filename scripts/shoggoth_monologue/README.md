# Shoggoth monologue — meetings, branches, endings

**Owner:** martin

Data and logic for everything the shoggoth says, in the fixed pattern of the game. It's plain Godot resources, so all of it is edited in the Inspector. There's no UI here: the cellar demo shows the bubbles, and the real basement scene will too.

**Content:** `content/cellar/shoggoth_monologue.tres`. Double-click it in the FileSystem dock and expand **Meetings**. Each text list is a sequence of bubbles: **+** adds one, and dragging the handle reorders.

## The pattern

| Meeting | Plays |
|---|---|
| 1 | `before` (no item) |
| 2–4 | `before` → *hand over the item* → `if_real` **or** `if_fake` → `after` (the next demand) |
| 5 (last) | `before` → *hand over* → `if_real` (A) **or** `if_fake` (B) → the **ending** |

**Endings:** after the last meeting's branch, one of `good_ending`, `neutral_ending` or `bad_ending` plays, based on the number of fakes brought over all meetings. The defaults follow `doc/design_jakub.md`: `good_min_fakes = 4` (4/4 fakes is good) and `bad_max_fakes = 0` (no fakes is bad); anything in between is neutral.

Adding a meeting is just another entry in `meetings`. Whichever meeting is last uses the endings.

## Emotions and actions (effects)

Bubbles can carry **tags** that the game strips before showing the text:

```
STRANGE... STRANGE. [suspicious]
BUT I SUPPOSE WE CAN MAKE IT WORK... [/suspicious]
[grow_tentacles]
```

- **`[tag]`** starts the effect with that `tag` when the bubble appears; **`[/tag]`** ends an emotion. Ends are applied before starts.
- **Repeats stack:** every `[tag]` adds one more copy, with its own fade-in. `[grow][grow][grow]` in one bubble applies it three times, and a later `[grow]` adds a fourth. `[/tag]` ends every copy of an emotion at once. Each copy of an action emits `action_taken`, and repeated entries in `past_actions` stack too.
- **A bubble with only tags** shows no box and moves straight on.
- **Screen events** (`SCREEN_TAGS`, handled by the basement, not effects): **`[slash]`** alone in a bubble makes the shoggoth strike the player: the box hides, the screen flashes red with a cut sound (`stings/slash` + `stings/scare_01`) and a jolt, then the next bubble shows (clicks can't skip it). Used in meeting 1 between "... A PIECE OF ME." and "NOW INSIDE YOU." (added by jakub).
- **Safety:** emotions still running when the meeting ends fade out by themselves.
- **Actions** (`permanent` on) can't be ended and stay for the rest of the game.
- **Checking tags:** `validate()` reports unknown tags and `[/tag]` on an action. The cellar demo prints these as warnings at start.

Effects are defined in the monologue's `effects` list as **`ShoggothEffect`** resources (`shoggoth_effect.gd`):

| Field | Kind | Meaning |
|---|---|---|
| `tag`, `permanent` | | Name used in bubbles; off = emotion, on = action |
| `fade_in`, `fade_out` | seconds | Transitions; an action uses only `fade_in` (how long it takes to happen) |
| `eye_shake` | absolute 0–1 | Jitter of the eyes |
| `eye_size` | absolute scale | 1 = unchanged |
| `eye_count` | **percent** | +0.5 = half as many more pit eyes open; −0.5 = half close |
| `change_eye_color`, `eye_color` | absolute | Eyes blend to this colour |
| `tentacle_count` | **percent** | +0.33 = a third more emerge; −0.25 = a quarter retract |
| `tentacle_thickness` | **percent** | +0.3 = 30% thicker |
| `tentacle_speed` | **percent** | +0.5 = 50% faster motion |
| `rumble` | absolute 0–1 | The room shakes (camera and chandelier) |

**How effects combine:** each effect copy fades its own strength 0→1 (and back), and its values apply in proportion to that strength. Percentages (counts, thickness, speed) add up: three copies of +0.25 thickness give ×1.75. Eye size multiplies: two copies of 1.4 give ×1.96. Shake and rumble take the strongest, and colours blend in turn.

**Extra tentacles and eyes** come from a hidden reserve built at start (`tentacle_reserve` and `eye_reserve` in the cellar demo; 1 = up to twice as many). That reserve caps how far stacked count effects can go, so raise it for an "enormous" ending; for example, 3 allows up to 4×. Each extra tentacle emerges or retracts on its own with the same path-following motion as the whole shoggoth.

**Persistence:** the cellar demo emits `action_taken(tag)` when an action happens, so the game can remember it. Its `past_actions` list re-applies earlier actions instantly at the start of a meeting.

Example effects: `suspicious`, `pleased`, `anger` and `grow_tentacles` (an action), tagged into meeting 2.

## Classes

- **`ShoggothMeeting`** (`shoggoth_meeting.gd`): `title`, `item_real`, `item_fake` (both empty means no hand-over), `before`, `if_real`, `if_fake`, `after`. `has_item()`.
- **`ShoggothMonologue`** (`shoggoth_monologue.gd`): `meetings`, `effects`, `good_min_fakes`, `bad_max_fakes`, `good_ending`, `neutral_ending`, `bad_ending`.
  - `sequence(meeting_index, brought_real: Array[bool]) -> Dictionary` returns `{title, before, item, real, after, ending}`. `meeting_index` starts at 0. `brought_real[i]` says whether the real item was brought to meeting i; a missing entry counts as real. `after` already contains the chosen branch plus either `after` or the ending.
  - `parse_bubble(text) -> {text, starts, ends}` (static), `find_effect(tag)`, `validate() -> PackedStringArray`.
  - `count_fakes(brought_real) -> int`, `ending_for(fakes) -> Ending`, `ending_lines(ending)`.
  - `enum Ending { NONE, GOOD, NEUTRAL, BAD }`.

## Playtesting

**Fast, text only:** `sandbox/martin/monologue_test/monologue_test.tscn` (F6). Click through every meeting, pick real or fake at each hand-over, jump between meetings and see which ending you reach, with effect tags shown as notes. No animations.

**In the basement:** `scenes/basement/basement.tscn` (F6), Inspector group **Monologue (playtest)**, used when it's started on its own; in the game, `scripts/story/story_state.gd` decides:
- `meeting` (1–5) picks which meeting plays when you reach the pit.
- `brought_real_book`, `brought_real_skeleton`, `brought_real_dog` and `brought_real_girl` choose real or fake for each item; at meeting 5 they also decide the ending.
- `past_actions` lists actions from earlier meetings (for example `grow_tentacles`), already in place at the start.
- A prompt shows the meeting, the item and the resulting ending.
- **1–9** work on the monologue's effects in list order, for tuning without dialogue: an emotion toggles on/off, and an action adds one more copy per press. Use them with F3 so the shoggoth is visible.
- **F3** wakes the shoggoth without the monologue.
