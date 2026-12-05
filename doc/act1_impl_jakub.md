# Act 1 — implementation guide (for Filip)

**Author:** Jakub (puzzle & sequence design). **Implements:** Filip.
**Matches:** the grey-box prototype in `sandbox/jakub/act1_proto/` as of 2026-12-05.

## How to use this doc

| Need | Where |
|---|---|
| *Why* each beat exists, story, intent | [act1_jakub.md](act1_jakub.md) |
| *Exact* layout, numbers, NPC scripts, flags, lines | **this file** |
| How it *feels* | Play the prototype: open `sandbox/jakub/act1_proto/street.tscn`, press F6 (controls in its README) |
| Whole game, other acts | [design_jakub.md](design_jakub.md) |

- **The prototype is a reference, not code to ship.** Don't copy `proto_*.gd` and never reference `sandbox/` from game code. It has no physics, no art and fakes its lights with a distance check. Rebuild with real systems (CharacterBody2D, real lights, prefabs per CLAUDE.md A5). How you build the systems is your call.
- **Units:** prototype pixels. The floor is `y = 0`, negative `y` is up. The player is 56 px tall standing, 32 crouching. Scale everything by the same factor to fit the art; the *ratios* (distances vs. light radius vs. view range) are what make the puzzles work.
- If this file and the prototype ever disagree, the prototype wins; tell Jakub.

---

## 1. Scenes and flow

| Scene | Contains | Spawns (= checkpoints) |
|---|---|---|
| **Street** (shared by all acts; act 1 uses x 60–1920) | Your house + basement hatch, girl's house, old man's house exterior, side yard | `start` (A, hatch), `porch` (after leaving by the front door), `side_yard` (E) |
| **Old man's house** (interior) | Hallway → living room → study | `front` (B), plus checkpoints `living_room` (C) and `study` (D) |
| Basement (3D, Martin) | Bogeyman demand + delivery | — |

Flow: basement → **street** `start` → old man's front door → **house** `front` → study window → **street** `side_yard` → (optional good deed at the girl's window) → hatch → basement.
The house's front door also leads back to the street (`porch` spawn, just outside the porch light).

---

## 2. Systems to build (each with a pass/fail check)

| # | System | Behaviour | Check |
|---|---|---|---|
| S1 | **Walk + crouch** | Walk 170 px/s, crouch 80 px/s (hold). No jump. | Crouched player is ~half height and slower. |
| S2 | **"Is the player lit?"** | Test **one point**: 48 px above the floor standing, 24 crouching. Lit = inside any **on** light's radius **and** inside that light's room (x-range). | Standing at the edge of a light is lit, crouching at the same spot may not be. |
| S3 | **Low cover** | A crouched player inside a cover area is **not lit**, except by lights marked **ignores cover** (only the desk lamp). | Crouch in the hedge under the window candle → safe. Crouch under the desk with the desk lamp on → still lit. |
| S4 | **NPC vision → caught** | Caught = player lit **AND** an active NPC sees them: within `view range` horizontally, facing them (or facing both ways), and in the NPC's room. Then "Who's there?!", 1.4 s, restart. *(The doc also mentions line of sight; the prototype doesn't need it.)* | Lit but behind the NPC → safe. Lit in front → caught. |
| S5 | **Checkpoints** | Every spawn and checkpoint saves position **and all story flags**. Caught → restore both and reload the scene. | Caught in the study after taking the book → book is back on the shelf. |
| S6 | **NPC routines** | Step lists: `walk x`, `wait s`, `say line`, `face -1/1/both`, `hide` (leaves through a background door: invisible, no light, no vision), `show at x`, `call function`. Can loop. Can be replaced at runtime (lures). | See §5. |
| S7 | **Tentacle targets** | Three kinds: **lamp** (toggle on/off), **device** (radio: triggers a reaction), **signal** (counts uses; the NPC reacts each time and acts after N). The tentacle prefab already exists (`scenes/outside/tentacle/`, `scripts/outside/tentacle/README.md`), reach 160. | Porch lamp off from the hedge; radio lure; girl's lamp 3×. |
| S8 | **Triggers + subtitles** | One-shot x-range triggers with a condition. Lines queue as subtitles `Speaker: line`. | Each trigger in §3/§4 fires once. |
| S9 | **Interact + one item** | Interact within 45 px of a point when its condition is true. Player carries one item. | Take book → give book → get comic. |
| S10 | **Story flags across scenes** | Flags survive scene changes (street ↔ house) and are snapshotted by checkpoints. | See §6. |
| S11 | **Delivery to the basement** | Hand the carried item to Martin's basement and count fakes. | Comic = fake, book = real. |

Not in the prototype but in [act1_jakub.md](act1_jakub.md): a **crouch hint** the first time the old man appears at the window, and a **tentacle hint** when the porch lamp is in reach. Please add them.

---

## 3. Street (act 1 state)

Walkable x 60–1920. All positions are x on the floor unless a y is given.

| Element | Position | Details |
|---|---|---|
| Your house | x −200…260 | Decor. |
| **Basement hatch** | 230 | Spawn `start` (checkpoint A). Interact "Give the bogeyman what you carry" when carrying something → basement. |
| Girl's house | x 380…680 | Upstairs window 60×60 centred at (530, −200). |
| **Bedside lamp** (signal) | (515, −180), radius 28, room x 500–560 | Tentacle lamp. **On** on the way there; **off** on the way back until the window opens. See §5 *Girl*. |
| **Girl's window light** | (530, −200), radius 260 | Off until flag `girl_window_open`. Never dangerous (the girl has no vision). |
| Trigger *way there* | x 450–620 | If not `book_taken`: mother/girl lines (§7). |
| Trigger *awake hint* | x 380–700 | If `book_taken` and not `girl_window_open`: whisper. |
| Trigger *way back* | x 430–640 | If `girl_window_open` and not `gave_book`: girl talks to you. |
| Interact *give book* | 530 | If `girl_window_open` and `has_book` and not `gave_book`, and only after she has finished asking for it (`girl_sees_book` heard). |
| Broken streetlamp | 800 | Decor (dark). |
| Old man's house | x 1060…1520 | Front window x 1180 (y −145…−70). |
| **Hedge** (cover) | x 950…1260, 40 px tall | Crouch inside = hidden. |
| **Window old man** | x 1180, stands 70 px up (inside the window) | §5. |
| **Porch lamp** | (1330, −95), radius 130 | Tentacle lamp, on at start. Turning it off while he's at the window: "Bulb's gone again…" (he does **not** come out). |
| **Front door** | 1365 | Interact "Sneak inside" → house `front`. Only before `book_taken`. |
| Spawn `porch` | 1470 | Just outside the porch light (avoids a respawn-in-light loop). |
| Side yard | x 1580…1840 | Fence, "LOST DOG – BUDDY" poster at 1690. Spawn `side_yard` 1640 (checkpoint E). |

---

## 4. Old man's house

Walkable x 30–1290. Rooms (each NPC and each light only works inside its room): **hallway 0–400**, **living room 400–960**, **study 960–1300**.

| Element | Position | Details |
|---|---|---|
| Spawn `front` | 60 | Checkpoint B. Interact at 40 "Leave by the front door" → street `porch`. |
| Hallway window, kitchen back door | 90, 300 | Decor. **No NPC in the hallway** (safe breather). |
| Trigger *overhear* | x 150–260 | Once: overheard talk (§7). |
| Checkpoint C `living_room` | 430 | |
| **Kitchen doorway + radio** | 600 (radio at y −60) | Radio = tentacle **device** → doctor lure (§5). NPCs "hide" here (walk into the kitchen). |
| **Floor lamp** | (900, −110), radius 400, room 400–960 | Tentacle lamp, on. Lights the whole room. Turning it off = trap (§5). |
| Armchair + **doctor** | 860 | §5. |
| Checkpoint D `study` | 985 | |
| **Bookshelf** | 1015 | Interact "Take the fairy-tale book" if not `book_taken`. Next to the study door on purpose. |
| **Desk** (cover) | x 1110…1210, 45 px tall | Crouch under = hidden, **except from the desk lamp**. |
| **Desk lamp** | (1185, −75), radius 260, room 960–1300, **ignores cover** | Tentacle lamp, on. You must turn it off **and** hide. |
| **Study window** | 1280 | **Latched.** Interact "Climb out of the window" only after `window_open` → street `side_yard`. |

---

## 5. NPCs and their routines

| NPC | Height | Facing | View range | Candle radius | Speed | Room |
|---|---|---|---|---|---|---|
| Old man at the street window | 45 | both | 320 | 160 | — | street |
| Doctor | 50 | left (towards the living-room door) | 520 | — | 80 | 400–960 |
| Old man in the study | 70 | direction he walks | 300 | 120 | 60 | 960–1300 |

Lines are referenced by their **conversation id** in `content/dialogue/act1.json` (see §7).

**Old man at the street window** (loop, only while not `book_taken`):
wait 2 → appear at 1180 → `window_buddy` → wait 2.5 → leave → wait 5 → appear → `window_whistle` → wait 2.5 → leave → wait 3 → repeat.

**Doctor** sits in the armchair at 860 facing left, under the floor lamp.
- **Radio lure** (tentacle on the radio while he's sitting): `radio` (the crackle, then his line) → wait 0.8 → walks to 600 → into the kitchen → **5 s** → `radio_off` → walks back to 860, faces left. Ignored while he's already busy.
- **Floor lamp trap** (tentacle turns the lamp off while he's sitting): `floor_lamp_fuses` → wait 1 → walks to the lamp (900), faces right → wait 1 → lamp back **on** → back to 860, faces left. Teaches that lights can come back.

**Old man in the study** (starts when the book is taken; he's in the kitchen until then):
`book_missed` (from the kitchen) → wait 3 → appears at 975 facing right → walks to the shelf (1015) → wait 1 → `study_gone` → wait 2 → `study_doubt` → wait 1.5 → walks to the window (1270) → `study_stuffy` → wait 1 → **opens the window** (flag `window_open`, `window_open`) → walks back to 975 → leaves.

**Girl** (no body needed, she's in her window; she never catches you). Signal = the bedside lamp, only counted while `book_taken` and not `girl_window_open`:
1st tentacle use: `flicker_1` → 2nd: `flicker_2` → **3rd:** window light on, flag `girl_window_open`, `flicker_3`.

---

## 6. Story flags

| Flag | Set when | Read by |
|---|---|---|
| `dialogue:<id>`, `dialogue_resume` | Written by the Dialogue prefab (its `memory` is `State.flags`) | `once` conversations; resuming a talk cut off by a reload (§7) |
| `book_taken` | Take the book | Shelf, front door, window old man (gone), girl triggers, bedside lamp state |
| `has_book` | Take the book; cleared when given to the girl | Give interact, delivery |
| `window_open` | Old man opens the study window | Study window interact |
| `girl_window_open` | 3rd flicker of the bedside lamp | Window light, way-back trigger, give interact |
| `gave_book` | Give the book to the girl | Girl stops talking/taking |
| `has_comic` | Get the comic (the fake) | Delivery (= fake) |

The delivery result (book = real, comic = fake) is what the basement and the endings need. How it gets to Martin's basement (an existing autoload vs. a new one) is a shared-system decision: ask the team first (CLAUDE.md A4).

---

## 7. Dialogue

**All lines live in [`content/dialogue/act1.json`](../content/dialogue/act1.json)** (the source of truth for text; edit lines there, not in code). They're played by the **Dialogue prefab** (`scenes/dialogue/`, rules and API in `scripts/dialogue/README.md`): one conversation at a time, a bubble over the speaker when they're on screen, a subtitle otherwise (the kitchen, narration).

| When | Conversation id | Priority |
|---|---|---|
| Old man first at the window / porch lamp in reach | `hint_crouch`, `hint_tentacle` (once) | talk |
| Girl's window, way there | `girl_way_there` (once) | talk |
| Street window loop | `window_buddy`, `window_whistle` | bark (only if he's on screen and nothing else plays) |
| Porch lamp off while he's at the window | `porch_bulb` | event |
| Hallway | `overhear` (once) | talk |
| Radio / radio done / floor lamp trap | `radio`, `radio_off`, `floor_lamp_fuses` | event, talk, event |
| Book taken → study sequence | `book_missed`, `study_gone`, `study_doubt`, `study_stuffy`, `window_open` | event |
| Girl's window, way back (dark) | `girl_awake` (once) | talk |
| Bedside lamp flickers 1–3 | `flicker_1`, `flicker_2`, `flicker_3` (once) | event |
| Stepping into her light | `girl_sees_book` / `girl_sees_you` (once) | talk |
| Give the book | `give_book` (once) | event |
| Caught by an NPC | `caught_<npc name in snake_case>` | event |

Rules that fix the old subtitle queue: barks are dropped instead of piling up; reactions (events) play immediately and a cut conversation resumes afterwards; a `once` conversation counts as heard only after its last line, and a checkpoint saved mid-conversation resumes it from that line after getting caught; teleporting through a door cuts what's playing.

**The bogeyman doesn't speak on the street.** All its lines (the demand at the start, the delivery) belong to Martin's 3D basement scene, which uses the same Dialogue prefab. The delivery end screen in `level_book.gd` is a placeholder until then.

**Give the book:** the interact only appears once the girl has finished asking for it (`girl_sees_book` heard).

---

## 8. Playtest checklist (acceptance)

All of these pass in the prototype; the real act should pass them too.

1. **Hedge:** stand in front of the street window while the old man is there → caught (restart at the hatch or porch). Crouch inside the hedge → safe.
2. **Porch:** with the porch lamp on, walk to the door while he's at the window → caught. Tentacle the lamp off from the dark → "Bulb's gone again…", walk in → safe.
3. **Hallway:** no danger; the overheard talk plays once.
4. **Living room:** step into the room while the doctor sits → caught (restart at C). Tentacle the radio from the doorway → he leaves for ~5 s → you reach the study.
5. **Trap:** turn the floor lamp off → he walks over and relights it a few seconds later ("These old fuses…").
6. **Study:** take the book → he arrives about 3 s later. Standing in light → caught → restart at D with the book back on the shelf. Desk lamp **on** + under the desk → caught. Desk lamp **off** + under the desk → safe.
7. **Window:** latched until "Stuffy in here…"; then it leads to the side yard (E).
8. **No good deed:** walk past the dark girl's window (hear the whisper) → she never appears → deliver the **book** → 0 fakes.
9. **Good deed:** flicker the bedside lamp 3× → reactions, window opens → step into her light → she asks for the book (no give prompt until she's done) → give the book → get the comic → deliver the **comic** → 1 fake.
10. **Checkpoint restore:** getting caught anywhere puts you back at the last checkpoint with the flags exactly as they were there.

---

## 9. Open / your call

- **Rendering lights:** real 2D lights vs. shapes; must work on the web export (Compatibility renderer).
- **Tentacle darkness rule** (planned in `design_jakub.md`, not in the prototype): the tentacle only travels through darkness. Not needed for act 1 to work.
- **Input actions:** the prototype makes its own (`proto_*`) at runtime. The real game needs `move_left`, `move_right`, `crouch`, `interact` (plus the existing `tentacle`) in `project.godot`: a shared change, so ask first.
- **Hand-off to the basement and the fake count:** see §6.
