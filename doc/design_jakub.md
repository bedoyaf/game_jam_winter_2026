# Game design — "Everything will be OK (if)…"

Winter 2026 Game Jam (48 h). Theme: **"Everything will be ok (if)…"**

## Pitch

A bogeyman has taken your little sister into the basement. It says: **"EVERYTHING WILL BE OK IF YOU BRING ME…"** and its demands get worse each night: fairy tales, human bones, a dog, and finally another little girl.

You sneak through a dark town to get each item. Then you choose: bring the real thing to the bogeyman, or **give it to someone who needs it** and get a fake in return. **The bogeyman can't tell a fake from the real thing, and that is how you beat it.**

Dark atmosphere, but truth and love win over lies and hatred.

## Style

- Side-scrolling 2D, dark silhouettes against light and fog, inspired by Limbo (not a copy).
- Lighting drives both the look and the gameplay (Godot 2D lights and occluders).
- **The basement and every scene with the bogeyman are 3D.** The town is 2D.
- The web build uses the Compatibility renderer, so test lights there early.

## Team

| Who | Role |
|---|---|
| Jakub | Puzzle and sequence design |
| Filip | Godot programming: movement, crouching, light, all systems |
| Martin | 3D: the basement and the bogeyman interactions |
| Jaromír | 2D art |

## Controls

| Action | Notes |
|---|---|
| Walk left / right | |
| Crouch | Slower, harder to spot |
| Slide | Maybe, if time allows |
| Ladders | Maybe. **There is no jumping.** |
| Tentacle | Aim with the mouse, click to use (see below) |
| Interact | Talk, pick up, give an item |

## Core rules

- **Light is danger.** If an NPC sees you in the light, you're caught. Darkness keeps you hidden.
- **Caught means restart** from the last checkpoint.
- **You carry one item at a time.** You can never hold both the real item and its fake.
- **Good deed = give the real item to the person who needs it,** and they give you the fake. A good deed always means stepping into the light and being seen.
- **Good deeds aren't handed to you.** First you have to **get the person's attention with the tentacle**: flicker their lamp, ring their doorbell. Only then do they come out into the light, where you can give them the item. It's the reverse of the rest of the game: you *want* to be noticed, but only by that one person, so check that nobody hostile is watching first.
- **Every good deed is foreshadowed in an earlier act,** except act 1, which is the tutorial.

### Tentacle

The bogeyman gives you a shadow tentacle at the start: "Take this, it will help you bring my gifts."

- **Range-based:** it can reach targets within a fixed range around you. No cooldown and no energy.
- **Mouse aim:** hover a target in range to highlight it, click to use it.
- **What it does:** turn lamps off or on, short-circuit electric items (radio or TV as a lure, car alarm, flickering bulbs), make an NPC's flashlight die for a few seconds, pull small objects, **signal someone for a good deed** (flicker their lamp, ring their doorbell).
- **Darkness rule (planned):** the tentacle is made of shadow, so it only travels through darkness and retracts when it touches light. Turning off one lamp lets you reach the next one.
- **Risk (idea):** if an NPC sees the tentacle, they become more alert.

## Town layout

The town is one street, and each night opens more of it:

`Graveyard — Doctor's clinic — YOUR HOUSE (basement) — Girl's house — Old man's house — Park`

Your house is in the middle of town, so no act is a long walk. Acts 1, 3 and 4 go east; act 2 goes west. You pass the girl's house on acts 1, 3 and 4. In act 4, her porch light (home base) and your basement hatch are next door to each other.

- **Layout drawing:** [town_jakub.svg](town_jakub.svg)
- **The street is one scene shared by all acts.** Areas stay closed until their night: the clinic and graveyard (west) open on night 2, the park (east) on night 3.
- **Every house interior is its own scene:** the old man's house (act 1), the doctor's clinic (act 2) and the girl's house (act 4). The graveyard and the park are outdoors, part of the street.

## Acts

### Opening

Your sister is taken. In the basement the bogeyman gives you the tentacle and its first demand.

### Act 1: Fairy tales (tutorial)

- **Demand:** a book of fairy tales.
- **Real item:** the old man's fairy-tale book. You sneak into his house at night.
- **Stealth:** the **doctor is on a house call**. You hide while both of them move around with a candle and a lamp. You learn hiding, crouching and the tentacle (snuff a lamp, turn on the radio as a lure).
- **What you overhear (foreshadowing):**
  - The old man: his dog **Buddy** ran away. "He always came back when I whistled…"
  - The doctor: his students learn anatomy from a cracked, cheap plastic skeleton. "If only I had a proper specimen."
- **On the way there:** the girl's window is lit. Her mother: "No story tonight, sweetie, your book got ruined in the rain." The girl: "But I can't sleep without a story…"
- **Good deed:** on the way back her window is dark, but you hear her whisper "…can't sleep…". **Flicker her bedside lamp with the tentacle** (3×). She opens the window, her light falls on the street, and you step into it. She sees you: "Is that… a storybook?" Give her the book.
- **Fake:** her kids' magazine or comic ("You can have this, it's boring anyway").

### Act 2: Bones

- **Demand:** human bones.
- **Real item:** human bones from the graveyard (an old crypt or an open grave). The gravedigger patrols with a lantern.
- **Foreshadowing for act 3:** **Buddy** is seen digging in the graveyard, wearing his collar, and runs off.
- **Good deed:** take the real bones to the **doctor's clinic** next to the graveyard. **Ring the clinic's electric doorbell with the tentacle.** The doctor opens the door with a lamp ("At this hour?"), and you stand in his light with the bones. Ring it only when the gravedigger isn't looking. Now his students have a proper anatomy model.
- **Fake:** his old plastic skeleton.

### Act 3: Dog

- **Demand:** a dog.
- **Real item:** catch Buddy in the park, before the dog-catcher (van headlights, flashlight) gets him.
- **Escort:** Buddy follows you only through darkness and runs from light.
- **Foreshadowing for act 4:** you pass the girl's garden. She's sulking: "We're playing hide and seek tomorrow. I always lose, Daddy always finds me."
- **Good deed:** bring Buddy home to the old man. **Turn his porch lamp back on with the tentacle** (the one you turned off in act 1). He comes out: "The bulb… came back?" He sees Buddy waiting at the edge of the light and whistles, and Buddy runs to him, overcoming his fear of light.
- **Fake:** a plush dog.

### Act 4: Little girl

- **Demand:** a little girl, to trade for your sister.
- **Setup:** the girl is playing **hide and seek** with her parents, who search the house and garden with flashlights.
- **Stealth:** sneak into the house, find her hiding spot and whisper, "I know a better hiding spot." **If you gave her the book in act 1,** she recognises you ("You're the story boy!") and follows straight away.
- **Escort:** two people hiding at once. She replays your movement about a second behind you, and if either of you is lit and seen, she's found and you restart. The tentacle kills lights and lures the parents away.
- **The choice:** two directions.
  - **Good deed:** get her to **home base, the bright porch light**, without being found. She wins hide and seek for the first time and gives you her **doll** ("You're the best hider ever!"). No signal needed here: the escort is the challenge. (Optional: ring the doorbell at home base to call the win.)
  - **Real:** lead her to the basement hatch ("the best hiding spot ever").

### Endings

The ending depends on how many fakes you gave the bogeyman. **Still open to change.**

| Fakes (proposed) | Ending |
|---|---|
| **4 / 4** | **Good ending.** Giving the bogeyman fakes beats it somehow (how is not decided yet). |
| **1–3** | **Bittersweet.** Either your sister dies but the town is safe, or your sister is saved but the town is destroyed (not decided yet). |
| **0** | **Bad ending.** You and your sister die and everything is destroyed. Nothing is OK. |

## Foreshadowing map

| Good deed | Foreshadowed in |
|---|---|
| Book → girl | Act 1, on the way there (her window) |
| Bones → doctor | Act 1 (doctor on the house call) |
| Dog → old man | Act 1 (old man muttering) and act 2 (Buddy in the graveyard) |
| Girl → home base | Act 1 (can't sleep) and act 3 (always loses at hide and seek) |

## Build tasks

### Systems and prefabs

| Task | Notes | Owner |
|---|---|---|
| Player controller | Walk, crouch, slide (maybe), ladders (maybe), no jump | Filip |
| Tentacle | Range, mouse aim, `TentacleTarget` component; later the darkness rule. Jakub built a range-only prototype (`scripts/outside/tentacle/`) | Filip |
| Light prefabs | Switchable lamp, NPC flashlight/lantern cone, "is this point lit?" check, shadow-casting pushables, fuse box, timed lights (clouds, swinging lamp, headlights) | Filip |
| NPC patrol and detection | Patrol path, sees the player in light, caught → restart | Filip |
| Follower | Replays the player's path with a delay (Buddy, the girl); Buddy avoids light | Filip |
| One-item inventory and giving | Pick up, give to an NPC, receive the fake | Filip |
| Dialogue and barks | Dialogue prefab (`scripts/dialogue/README.md`): bubbles/subtitles, priorities, checkpoint-safe; lines per act in `content/dialogue/<act>.json` | Jakub |
| Checkpoints | Restart at the last checkpoint when caught | Filip |
| Bogeyman basement (3D) | Demands, take items, count fakes | Martin |
| Endings | 3 endings based on the fake count | Martin / Filip |
| Puzzle and sequence design | Beat-by-beat layout of each act: lights, NPC routes, checkpoints, dialogue | Jakub |

### Levels

| Level | Contents |
|---|---|
| Basement | Hub, bogeyman, sister |
| Street | Connects everything; the girl's window |
| Act 1: old man's house | Tutorial stealth and tentacle |
| Act 2: graveyard and clinic | Gravedigger, moon and clouds, Buddy cameo |
| Act 3: park | Dog-catcher, escorting Buddy |
| Act 4: girl's house and garden | Hide and seek, escorting the girl, porch light |

### Art and audio

2D art (Jaromír): silhouette sprites (player, bogeyman, NPCs, dog, girl), background layers, light textures, the tentacle, ambience, the bogeyman's voice, music.

## Open questions

- How do the fakes beat the bogeyman in the good ending?
- Which bittersweet ending: sister dies and the town is safe, or sister saved and the town destroyed?
- Who does audio?
- Is slide in or out?
- Are ladders in or out?
- Does seeing the tentacle make NPCs more alert?
- What do the item-giving and dialogue UI look like?
