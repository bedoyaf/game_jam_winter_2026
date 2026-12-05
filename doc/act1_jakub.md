# Act 1: Fairy tales — puzzle draft (jakub)

Draft for discussion. Overall design: `doc/design_jakub.md`.

> **Dialogue:** the quotes below are the first draft. The current lines (rewritten: sparse and eerie) are in `content/dialogue/act1.json`.

**Goal:** steal the old man's fairy-tale book, then either give it to the girl (and get her comic) or take it to the bogeyman.

**This act is the tutorial.** Teach one thing at a time, then test everything together:

1. Crouch behind cover
2. Use the tentacle on a lamp
3. Avoid a moving light
4. Lure an NPC with the tentacle
5. Exam: all of the above at once
6. The choice: step into the light on purpose

## Scenes

Act 1 uses two scenes. **Every house interior is its own scene.**

| Scene | Layout | Beats |
|---|---|---|
| **Town street** (shared by all acts) | [town_jakub.svg](town_jakub.svg) | 1–3, 7–8 |
| **Old man's house** (interior) | [act1_house_jakub.svg](act1_house_jakub.svg) | 4–6 |

- The old man's front door loads the interior scene (spawn at checkpoint B).
- The study window loads the street scene again, spawning in the **side yard** right of his house (checkpoint E). You never walk back through the house.

## Characters

| Who | Light | Behaviour |
|---|---|---|
| **Old man** | Candle (small radius) | Keeps coming to the front window to look out for Buddy. Sits in the kitchen while you're inside (you only hear him). Later checks the study. |
| **Doctor** | Sits under the floor lamp | On a house call. Sits in the armchair facing the hallway door. Gets up only when lured. |
| **Girl** | Bedside lamp, then window light | Only talks. Never catches you. Comes to the window only when you signal her. |

## Rule for being caught

You're caught when **you are lit AND inside an NPC's view cone** (the direction they face, with line of sight). Then they shout "Who's there?!", the screen fades and you restart at the last checkpoint.

Darkness alone always keeps you safe. Crouching makes you shorter, so low cover (a hedge, a desk) blocks light that would hit a standing player.

---

## Beat 0: Basement (3D, Martin)

The bogeyman: "EVERYTHING WILL BE OK… IF YOU BRING ME A BOOK OF FAIRY TALES." It gives you the tentacle. You climb out of the hatch onto the street.

## Beat 1: Girl's window, on the way there (no danger)

**Checkpoint A** at the hatch.

- Her bedroom window is upstairs and lit. Its light falls on the house wall, not on the street, so there's nothing to avoid yet.
- When you walk below it, you overhear (subtitles):
  - **Mother:** "No story tonight, sweetie. Your book got soaked in the rain."
  - **Girl:** "But I can't sleep without a story…"
  - **Mother:** "Just close your eyes. There's nothing out there."
  - **Girl:** *(quietly)* "There is. A shadow. Under my window."
- **Purpose:** sets up the good deed and the act 4 fear.

## Beat 2: Front garden — learn to crouch

- A low hedge runs below the old man's front window.
- **The old man comes to the window** with his candle every ~6–8 s. He stands there for ~2 s, looking out into the dark:
  - "Buddy? …Is that you, boy?"
  - *(whistles)* "You always came back when I whistled…"
- His candle lights the area just in front of the window. **If you stand, your head is lit and he sees you.** If you crouch behind the hedge, you're hidden.
- **Hint:** the first time he appears, show the crouch key prompt.
- **What it teaches:** light plus eyes means danger; crouching behind low cover keeps you hidden.

## Beat 3: Porch — learn the tentacle

- The front door is ajar (the doctor just came in). The **porch lamp** lights the whole doorstep.
- The old man still visits the window, and the doorstep is in his view. You can't wait by the door under the lamp.
- **Solution:** from the dark end of the hedge, use the **tentacle on the porch lamp** (in range). It goes out. Walk through the door during the dark.
- If he's at the window when it goes out: "Bulb's gone again…" He does **not** come out, because this is a safe first use.
- **Hint:** tentacle prompt when you're in range of the porch lamp.
- **What it teaches:** the tentacle turns lights off from a distance.

## Beat 4: Hallway — breather, overheard talk

**Checkpoint B** inside the door.

- The hallway is dark and empty, with no danger. (There used to be a candle patrol and a coat nook here; we cut it so the tutorial isn't too long.)
- **Overheard as you walk through** (the old man in the kitchen talking to the doctor in the living room):
  - **Old man:** "Twelve years he slept at my feet. Then one night he just… ran."
  - **Doctor:** "He'll come back, Walter. Dogs do."
  - **Doctor:** "Meanwhile I'm teaching anatomy with a plastic skeleton missing half its ribs. The students call him Mr. Bones. They laugh more than they learn."
  - **Old man:** "So get them a real one."
  - **Doctor:** "Ha! From where, the graveyard?"
- **Purpose:** foreshadows act 2 (the doctor and the graveyard) and act 3 (Buddy). Also a short breather between the porch and the living room.

## Beat 5: Living room — lure with the tentacle

**Checkpoint C** at the living-room door.

- The **doctor sits in the armchair under the floor lamp**, facing the hallway door, so the whole room is lit and in his view. The study door is on the far side.
- The kitchen door is in the middle of the back wall. Through it you can see the old man's **radio** (a tentacle target). The old man is in the kitchen too.
- **Solution:**
  1. From the dark doorway, use the **tentacle on the radio**. It switches on, loud and crackling.
  2. **Doctor:** "Walter, your radio's acting up again!" He gets up, walks into the kitchen and stays there ~5 s.
  3. Cross the lit room to the study door while he's gone.
- **Trap (optional):** snuffing the floor lamp instead doesn't help. The doctor stands up in the dark, turns towards the lamp, which is on your path, and switches it back on: "These old fuses…" That teaches that lights can come back on.
- **What it teaches:** the tentacle can move people, not just lights.

## Beat 6: Study — exam

**Checkpoint D** in the study doorway.

- The book is on a shelf **next to the study door**. A desk with a **desk lamp** stands further in; the **window** at the far right is **latched**.
- **Pick up the book** (interact). Footsteps start straight away:
  - **Old man:** *(from the kitchen)* "Doctor? Did you take something from the study?"
- About 3 s later he walks in from the left with his candle. You can't escape (the window is latched), so you have to:
  1. **Snuff the desk lamp** with the tentacle. It shines down over the desk, so it lights you even under it.
  2. **Crouch under the desk.** His candle radius doesn't reach the floor there.
- He walks to the shelf and looks around:
  - "Martha's book… gone?" *(pause)* "…No. I must have moved it. I'm getting old."
- He walks to the window: "Stuffy in here…", **opens it**, and goes back out. Now you climb out (an interact prompt, no jumping).
- **What it tests:** tentacle, crouch and timing together, under time pressure.

## Beat 7: Side yard (street scene)

**Checkpoint E** in the side yard, right of the old man's house.

- On the side-yard fence: a "**LOST DOG — BUDDY**" poster with a whistle drawing.
- Walk west past the hedge. The old man is in the study now, so his window is empty and it's safe.

## Beat 8: Girl's window, on the way back — the choice

- **Her window is dark now.** Her mother has gone; she's lying awake. When you walk past you hear her whisper: *"…can't sleep… can't sleep…"* That's the only hint. If you just walk on, you deliver the real book.
- **The signal:** use the **tentacle on her bedside lamp** (just inside the window, in reach from the street). Each flick gets a reaction:
  1. *(inside)* "…Mom?"
  2. *(inside)* "…Is someone there?"
  3. **She opens the window and leans out.** "Is it you? The shadow? …I'm not scared of you." Her light now falls onto the street in a wide patch.
- **Step into her light**: she sees you, and nothing bad happens. That's the point.
  - **Girl:** "Hey! …Are you the shadow?" *(pause)* "No… you're just a kid."
  - If you're carrying the book: "Is that… a storybook? Can I have it? Please? I can't sleep."
  - **Interact = give the book.**
  - **Girl:** "Thank you! You can have this, it's boring anyway." She gives you her **comic** (the fake).
  - Remember that you gave her the book; act 4 uses it.
- **What it teaches:** the tentacle can also turn lights *on* and call people. Not every light is a threat; being seen on purpose is how you do good. Every later good deed starts with a signal like this (see `design_jakub.md`).

## Beat 9: Basement (3D, Martin)

Give the bogeyman whatever you're carrying (the book or the comic).

- **Bogeyman with the comic:** "…FAIRY TALES. GOOD." (It can't tell the difference.)
- Count it as a fake if it was the comic.

---

## What Filip needs for act 1

| System | Used in |
|---|---|
| Crouch (shorter hitbox, slower) | Beats 2, 6, 8 |
| "Is the player lit?" check, including low cover blocking light | All beats |
| NPC view cone plus caught → restart at checkpoint | Beats 2–6 |
| NPC patrol with waypoints and wait times | Old man (front window loop, study) |
| NPC reaction: walk to a target, wait, return | Doctor (radio), old man (study) |
| Background door that NPCs walk through (kitchen) | Beat 5 |
| Lamp with a TentacleTarget (toggle on/off, optionally relit by an NPC) | Beats 3, 5, 6, 8 |
| Signal target: counts tentacle uses, NPC reacts each time, opens after N | Beat 8 (girl's bedside lamp) |
| Radio with a TentacleTarget (turns on, makes noise) | Beat 5 |
| Pick up one item and give it to an NPC | Beats 6, 8 |
| Overheard dialogue (area trigger + subtitles) | Beats 1, 2, 4, 5, 6, 8 |
| Checkpoints | A–E |
| Key prompts (crouch, tentacle, interact) | Beats 2, 3, 6 |

## Open questions

- Is the old man's name **Walter** and his late wife **Martha**? Placeholder names.
- Should NPCs ever relight a snuffed lamp (the beat 5 trap), or do lamps stay off?
- How long can the dialogue lines be before players stop reading?
