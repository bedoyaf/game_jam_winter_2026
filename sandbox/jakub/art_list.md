# Art to draw

Jam rule: **no AI-generated art.** Everything below is drawn by us, or taken from free, human-made assets (note the source and license, like `content/sfx/CREDITS.md`).

Tick items off as they land in `content/sprites/...`. Priority: **P1** = act 1 playable (now), **P2** = menus, UI and the shared street, **P3** = acts 2–4.

## How to draw for this game

- **Style:** dark silhouettes against light and fog (Limbo-like). Faces barely visible; shapes and poses do the talking.
- **Characters face right.** The game mirrors them for walking left.
- **Same canvas for every frame of a character,** feet always on the same pixel. Player: 1600×2560 canvas, feet at (777, 2034), figure about 1790 px tall.
- **Size in the world, relative to the player (player = 1):** adult ≈ 1.25, house front ≈ 5.4 high, window ≈ 1.25×1.35, street lamp ≈ 2.2.
- **Transparent PNG,** one file per frame, `snake_case` names (e.g. `doctor_walk_01.png`).

## Characters (2D)

| Pri | Character | Have | Still to draw |
|---|---|---|---|
| P1 | **Player (boy)** | idle breathing ×2, look-back, run ×8 | **crouch idle, crouch walk** (now a squashed run), reaching pose while the tentacle is out |
| P1 | **Old man** | front-facing still (his window); **walk** `right_walking1–4` (shaky gait + idle tremble, act 1 study, act 3 door) | **walk cycle** (study scene, window routine), standing side view, holding a candle |
| P1 | **Doctor** | nothing (grey box) | **idle sitting in the armchair, walk cycle**, reaching for the radio / floor lamp |
| P1 | **Girl** | nothing | **at her window** (torso: sleepy, then looking out), reaching out to take the book |
| P1 | Mother | nothing | silhouette at the girl's window (only a voice right now, optional) |
| P3 | Girl, full body | — | walk, crouch, follow (act 4 escort), sulking in the garden (act 3) |
| P3 | **Buddy the dog** | **sitting** 1–2, **running** 1–3 (act 3) | walk, run, dig (act 2), cower from light, follow (act 3) |
| P3 | Gravedigger | — | walk with lantern, look around (act 2) |
| P3 | Dog-catcher | — | walk with flashlight (act 3) |
| P3 | Girl's parents | — | walk, search with flashlights (act 4) |
| P3 | Doctor at the clinic door | — | opening the door holding a lamp (act 2) |
| P3 | Old man on his porch | — | whistling, kneeling to hug Buddy (act 3) |

## Act 1: street (P1)

Each one replaces a grey box in `scenes/outside/level_book/level_book.tscn` (node name in brackets).

- [ ] **Sky / background:** night sky, distant rooftops for parallax (`Sky`)
- [ ] **Snowy street ground** (`Street/Ground`)
- [ ] **Your house** front (`YourHouse`) + **basement hatch** (`Hatch`)
- [ ] **Girl's house** (`GirlHouse`) + **her window** (`GirlWindow`) + **bedside lamp** (tentacle flicker target)
- [ ] **Old man's house** (`OldManHouse`), **front window** (`OldManWindow`), **door** (`Door`), **porch + porch lamp**
- [ ] **Hedge** to hide in (`Hedge`), **fence** (`Fence`)
- [ ] **Street lamp**, working (`scenes/outside/objects/street_lamp.tscn`) and **broken** (`BrokenStreetlamp`)
- [ ] **"Lost dog: Buddy" poster** (`LostDogPoster`)

## Act 1: old man's house interior (P1)

- [ ] Walls / wallpaper, floor, ceiling (`House/Wallpaper`, `Floor`, `Ceiling`, walls)
- [ ] Front door, kitchen doorway, kitchen back door
- [ ] Windows: hallway, **study window** (it opens: closed + open versions)
- [ ] **Radio**: drawn (`content/sprites/inside/items/radio.png`), still needs wiring in
- [ ] **Floor lamp** and **desk lamp** (the tentacle targets; `scenes/outside/lamp/lamp.tscn` is boxes now)
- [ ] **Armchair** (the doctor sits in it)
- [ ] **Bookshelf**, **desk** (you hide under it)

## Items (P1 for act 1, P3 for the rest)

Each needs a world sprite and a small icon for "carrying: …".

| Act | Real item | Fake |
|---|---|---|
| 1 | **fairy-tale book** | **girl's comic / kids' magazine** |
| 2 | human bones | old plastic skeleton |
| 3 | (Buddy) | plush dog |
| 4 | (the girl) | her doll |

## Effects (P1)

- [ ] **Tentacle:** a texture for the stretching body and a tip/hand. Right now code draws it as a wavy black line.
- [ ] Snowflake sprite(s) (snow is a shader now) and a snow-clump sprite for the snow kicked up by the feet (`SnowKick` on the player, plain squares now)
- [ ] Highlight ring on tentacle targets (now a code-drawn circle)
- [ ] Optional: light cone / halo textures, fog layer

## UI (P2)

- [ ] **Title lettering:** "Everything will be OK (if)…" (hand lettered)
- [ ] Main menu background, pause menu frame
- [ ] Interact prompt (E key), "carrying" item slot
- [ ] "Caught" screen or effect
- [ ] Dialogue bubble frame (optional; now plain text with an outline)
- [ ] Mouse cursor for aiming the tentacle
- [ ] Opening: the sister being taken (a few still frames)
- [ ] Ending screens ×3 (good, bittersweet, bad)

## Acts 2–4 locations (P3)

- **Act 2, graveyard and clinic** (now playable as grey boxes in `scenes/outside/level_bones/`, so these are P1 for act 2): **clinic front** with door, wall lamp, **electric doorbell**, bench, bushes and the **light switch** on a pole; **guard's booth** with a radio; cemetery gate and fence; gravestones and a low wall; the **tree with eyes** (eyes open/closed); two tall graveyard lamps; **film projector** on a stand and a **screen** on poles; crates; **the skull**; moon and clouds
- **Act 2 people:** doctor (sitting, walking with a candle, asleep, standing), guard (asleep in the booth, awake with a flashlight), kids (Pete standing; Ben, Lucy, Max, Ivy, Sam sitting, running away)
- **Act 3, park** (now playable as grey boxes in `scenes/outside/level_dog/`, so these are P1 for act 3): park trees, the **trap bush** (with eyes), **park lamps** (orange tall ones that burn down, short yellow ones; lit/flickering/off), **the candle** (on the ground, held in the hand), the old man's **garden gate** (open/closed), **gate button** on his house wall, **kennel**; darkness effects (eyes opening in the dark, being eaten)
- **Act 3 people:** **Buddy** (sitting, following/trotting, in his kennel), the old man at his door (grateful, holding the plush dog). **Done:** Buddy sitting/running, old man walk, plush dog (`content/sprites/inside/items/plushie_dog.png`)
- **Act 4, the girl's house** (now playable as grey boxes in `scenes/outside/level_girl/`, so these are P1 for act 4): her **front door** on the street; inside: hall with the **HOME BASE** sign and rug, **coat rack**, living room with **sofa, armchair, TV** (on/off), kitchen with **table** (tablecloth to the floor), **counter + kettle** (steaming), three **floor lamps** (on/off), the **ladder** nook; **attic** with boxes, the **chest** she hides in (lid open/closed) and the moonlit **window**
- **Act 4 people:** **Dad** (counting with his eyes covered, walking, looking into a hiding spot, relighting a lamp, cheering), **Mom** (same), **the girl** full body (walking, crouching, celebrating, holding out her doll), **the doll**

## 3D basement (Martin, all acts)

Model by hand or use free human-made assets (note the source):

- basement room, stairs and the hatch from inside
- **the bogeyman** (the game's key character)
- the sister
- the delivered items shown in 3D (book, bones, dog, doll / girl)

## Not art, but check the jam rules

These weren't drawn by an AI image tool, but they were **written by an AI (Claude) as code or text.** Check whether the rules count them:

- **Code-drawn visuals:** the tentacle line, target highlight rings, the snow and lighting shaders, the grey-box placeholders. Drawn tentacle and snow art (above) would replace the first two.
- **Dialogue lines** in `content/dialogue/act1.json` were drafted by Claude. If writing counts, rewrite them in your own words.
- **Fine:** fonts and sound effects are human-made free assets (credited), and the voice lines are your own recordings (only the audio cleanup is processing).
