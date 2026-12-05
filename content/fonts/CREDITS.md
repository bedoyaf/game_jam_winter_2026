# Fonts: sources and licenses

All fonts come from the official Google Fonts repository (github.com/google/fonts) and may be bundled with the game. Each folder keeps its license file next to the fonts; keep them there.

| Files | Font | Author | License | Used for |
|---|---|---|---|---|
| `storybook/im_fell_english_regular.ttf`, `_italic.ttf` | IM Fell English | Igino Marini | SIL OFL 1.1 (`storybook/ofl.txt`) | **Project-wide default font** (`project.godot` → GUI → Theme → Custom Font) |
| `storybook/im_fell_english_sc.ttf` | IM Fell English SC (small caps) | Igino Marini | SIL OFL 1.1 | Spare: titles, chapter cards |
| `typewriter/special_elite_regular.ttf` | Special Elite | Astigmatic | Apache 2.0 (`typewriter/special_elite_license.txt`) | Spare: notes, posters, hints |
| `typewriter/courier_prime_*.ttf` | Courier Prime | Alan Dague-Greene | SIL OFL 1.1 (`typewriter/courier_prime_ofl.txt`) | Spare: typewriter body text |

All of them cover the characters the game uses, including "…", "—", "·" and Czech letters.

To use a spare font on one label: Inspector → Theme Overrides → Fonts → Font (or set `font` in its LabelSettings).
