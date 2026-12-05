# DialogueTrigger: place a conversation in a level without code

**Owner:** filip. Works in every outside level (anything extending `OutsideLevel`), including nodes inside `street.tscn`.

## Use it
1. Write the conversation in the act's JSON (`content/dialogue/actN.json`, format in `scripts/dialogue/README.md`).
2. Instance `scenes/dialogue_trigger/dialogue_trigger.tscn` in the level, move it to the right x and set `dialogue_id`.
3. Press F6. The level finds every DialogueTrigger at start and wires it up.

## Exports
| Export | What it does |
|---|---|
| `dialogue_id` | Conversation id in the JSON |
| `mode` | `WALK_IN`: plays when the player walks into the range, once per load. `INTERACT`: shows `prompt`; E plays it |
| `prompt` | Interact prompt, e.g. "Talk to her" |
| `half_width` | WALK_IN range: this many world units each side of the node (drawn as a blue box in the editor) |
| `requires_flag` / `blocked_by_flag` | Only active while that flag is set / not set (empty = ignored) |
| `sets_flag` | Set when the conversation has played to the end. Use it to chain triggers (one trigger's `requires_flag`) |
| `speaker`, `speaker_name`, `bubble_height` | Optional: bubbles for `speaker_name` show over `speaker`. NPCs in the level's `npcs` already have bubbles |

The INTERACT prompt hides while the conversation plays, and for good once a `"once": true` conversation has been heard. Everything else about the conversation (priority, once, key-advance, styles) is set in the JSON.

## How it works
The node only holds settings (group `dialogue_trigger`). `OutsideLevel._build_dialogue_triggers()` turns each one into an `add_trigger` / `add_interact` and calls `Dialogue.play(dialogue_id)`.

**Depends on:** `OutsideLevel`, `Dialogue`. Test: `sandbox/filip/dialogue_trigger_test/dialogue_trigger_test.tscn` (headless, 14 checks).
