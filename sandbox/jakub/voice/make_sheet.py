"""Build the voice recording sheet (markdown) + lines.csv (code -> sound name) from the game's text."""
import csv, json, re, sys
root = sys.argv[1]
OUT = root + "/sandbox/jakub/voice/"

# ---- characters: code, folder, how to perform, palette, pitch shift (semitones), formant, extra fx
CHARS = {
	"Girl":    ("GI", "girl",    "Alice, ~8. Your lightest, smallest head voice, soft and a bit sleepy.", "mi, na, pi, la, wee", +5, "shifted", ""),
	"Mom":     ("MO", "mom",     "Alice's mom. Gentle, warm, a little breathy, slightly higher than your normal voice.", "la, mm, ne, ha", +3, "shifted", ""),
	"Dad":     ("DA", "dad",     "Alice's dad. Your normal voice, big, bouncy and playful.", "ba, bo, ha, wah, dum", 0, "preserved", ""),
	"Old man": ("OM", "old_man", "Walter. Low, slow, tired; let the voice crack a little.", "mm, hrm, wuh, oh, neh", -2, "preserved", "tempo=0.95 + slight shake (tremolo)"),
	"Doctor":  ("DO", "doctor",  "Clipped, precise, a bit nasal and fussy.", "tek, pe, ti, ka, hm", -1, "preserved", ""),
	"Guard":   ("GU", "guard",   "Gruff, chesty, gravelly, grumpy.", "grm, buh, dah, hmph", -3, "preserved", ""),
	"Pete":    ("PE", "pete",    "Kid. Whiny, nervous.", "di, ba, ta, ne", +4, "shifted", ""),
	"Ben":     ("BE", "ben",     "Kid. Trying to sound tough (then panics).", "bo, da, tuh", +3, "shifted", ""),
	"Lucy":    ("LU", "lucy",    "Kid. Bright, bossy.", "li, la, ti", +6, "shifted", ""),
	"Max":     ("MA", "max",     "Kid. Cocky show-off, fast.", "ma, ba, dah", +3, "shifted", ""),
	"Ivy":     ("IV", "ivy",     "Kid. Small, sharp, skeptical.", "i, ti, ni", +7, "shifted", ""),
	"Sam":     ("SA", "sam",     "Kid. Timid, quiet.", "su, mu, hm", +5, "shifted", ""),
	"Eric":    ("ER", "eric",    "The boy (player). Young, breathless.", "na, wa, eh", +3, "shifted", ""),
	"Sister":  ("SI", "sister",  "Eric's little sister. Playful, giggly.", "ya, hi, ti", +6, "shifted", ""),
}
ALIAS = {"Mother": "Mom"}

# manual delivery notes (act, key, i) -> note; otherwise derived from punctuation
NOTE = {
	(1, "window_whistle", 1): "REAL WHISTLE, not mumble: two notes, calling a dog",
	(1, "girl_awake", 1): "sleepy, counting, slow",
	(1, "girl_awake", 2): "sleepy, counting, slower",
	(1, "girl_awake", 3): "sleepy sigh",
	(1, "girl_way_there", 4): "scared, half whisper",
	(1, "flicker_3", 2): "scared, stammering",
	(1, "girl_sees_book", 1): "surprised, relieved, a little giggle",
	(1, "girl_sees_you", 1): "surprised, relieved, a little giggle",
	(1, "give_book", 1): "shy, quiet",
	(1, "overhear", 3): "soothing, patient",
	(1, "radio", 1): "annoyed, calling to another room",
	(1, "study_gone", 1): "confused, to himself",
	(1, "study_doubt", 1): "unsure, to himself",
	(1, "study_doubt", 2): "sad little laugh",
	(2, "doctor_sad", 1): "gloomy sigh",
	(2, "doctor_relit", 1): "satisfied grunt, one syllable",
	(2, "pete_scared", 3): "SCREAM, kid, running away",
	(2, "lamp_2_off", 1): "GASP first, then a whisper",
	(2, "watchman_grumble_1", 1): "grumbling to himself",
	(2, "watchman_grumble_2", 1): "grumbling to himself",
	(2, "doctor_woken", 1): "groggy, just woke up",
	(2, "give_skull", 1): "kind, a bit sad",
	(3, "girl_hide_seek", 1): "counting fast, then shout",
	(3, "girl_hide_seek", 2): "worried, to herself",
	(3, "old_man_buddy", 1): "overjoyed, voice cracks",
	(3, "old_man_buddy", 3): "grateful, emotional",
	(4, "count", 1): "counting slowly, playful",
	(4, "dad_check_3", 1): "sing-song, teasing",
	(4, "dad_lamp", 1): "playful, sing-song at the end",
	(4, "dad_tv", 1): "amused",
	(4, "girl_found_dad", 2): "whiny giggle",
	(4, "girl_found_mom", 2): "whiny giggle, 'Mooom'",
	(4, "girl_found", 1): "squeak, then surprised",
	(4, "girl_wins", 1): "SHOUT, cheering, jumping",
	(4, "girl_wins", 5): "whisper, happy",
	(4, "caught_dad", 1): "cheerful, then shocked in the middle",
}
SKIP_SOUND = {(2, "guard_snore", 1), (2, "doctor_snore", 1)}  # snoring sfx already exists


def syl(text):
	words = re.findall(r"[A-Za-z']+", text)
	n = sum(max(1, len(re.findall(r"[aeiouy]+", w.lower().rstrip("e") or w.lower()))) for w in words)
	return max(1, n)


def auto_note(text):
	t = text.strip()
	caps = re.search(r"\b[A-Z]{3,}\b", t)
	if t.endswith("?!") or t.endswith("!?"):
		return "startled, loud ↗"
	notes = []
	if t.startswith(("…", "...")):
		notes.append("hesitant start")
	if t.endswith("?"):
		notes.append("question ↗ rising")
	elif "!" in t or caps:
		notes.append("loud, excited" + (" (stress the CAPS word)" if caps else ""))
	if t.endswith(("…", "...")) and not t.endswith("?"):
		notes.append("trailing off ↘")
	return ", ".join(notes) or "calm, normal"


rows = {}  # char -> list of (act, key, i, text, note, sound)
for act in (1, 2, 3, 4):
	d = json.load(open("%s/content/dialogue/act%d.json" % (root, act), encoding="utf-8"))
	for key, conv in d.items():
		if not isinstance(conv, dict):
			continue
		for i, line in enumerate(conv.get("lines", []), 1):
			who = ALIAS.get(line[0], line[0])
			if who not in CHARS or (act, key, i) in SKIP_SOUND:
				continue
			text = line[1]
			slug = CHARS[who][1]
			rows.setdefault(who, []).append((act, key, i, text, NOTE.get((act, key, i), auto_note(text)),
											 "characters/%s/act%d_%s_%d" % (slug, act, key, i)))

# cutscenes (sound names for sfx() tracks)
CUT = [
	("Eric", "start", "Wait for me!", "out of breath, calling ahead"),
	("Sister", "start", "You can't catch me!", "playful, laughing, running"),
	("Sister", "start", "Huh, what is that?", "curious ↗"),
	("Girl", "good", "He saved us!", "happy, cheering (Alenka = Alice)"),
	("Sister", "good", "Everything is fine!", "happy, relieved"),
	("Eric", "neutral", "Bastard!", "furious, crying (speaker not named in the cutscene: probably Eric)"),
	("Eric", "neutral", "Give her back!", "furious, pleading"),
	("Eric", "neutral", "You said everything will be fine!", "crying, broken"),
	("Eric", "bad", "Noooo", "long anguished NO"),
	("Eric", "bad", "Master release me please", "begging, defeated"),
]
n_cut = {}
for who, scene, text, note in CUT:
	n_cut[(who, scene)] = n_cut.get((who, scene), 0) + 1
	rows.setdefault(who, []).append(("cut", scene, n_cut[(who, scene)], text, note,
									 "characters/%s/cutscene_%s_%d" % (CHARS[who][1], scene, n_cut[(who, scene)])))

# ---- monster (full dub) from the shoggoth monologue
TAG = re.compile(r'\[/?[A-Za-z0-9_]+\]')
STR = re.compile(r'"((?:[^"\\]|\\.)*)"')
s = open(root + "/content/cellar/shoggoth_monologue.tres", encoding="utf-8").read()
monster = [("Park (act 3, the thing in the bushes)", [("park", "…closer… closer…", "whisper, hungry, drawn out"),
													  ("park", "MINE.", "sudden, deep, final")])]
meeting = ""
FIELD = {"before": "(before the item)", "if_real": "(right item)", "if_fake": "(fake item)", "after": "(after the item)", "good_ending": "Good ending",
		 "neutral_ending": "Neutral ending", "bad_ending": "Bad ending"}
for m in re.finditer(r'^(title|before|if_real|if_fake|after|good_ending|neutral_ending|bad_ending) = (.*)$', s, re.M):
	k, v = m.group(1), m.group(2)
	if k == "title":
		meeting = v.strip('"')
		continue
	lines = [TAG.sub('', x.replace("\\'", "'").replace('\\n', ' ')).strip() for x in STR.findall(v)]
	lines = [x for x in lines if x]
	if not lines:
		continue
	title = FIELD[k] if k.endswith("ending") else ("%s %s" % (meeting, FIELD[k])).strip()
	tag = re.sub(r'\W+', '_', title.lower()).strip('_')
	mon = []
	for x in lines:
		if x.strip(". ") == "":
			mon.append((tag, x, "a long slow breath (no words)"))
		elif re.fullmatch(r"[^A-Za-z]+", x):
			mon.append((tag, x, "GARBLED: inhuman screech/growl, no words, 1-2 s"))
		else:
			note = "slow, deep, deliberate"
			if x.endswith("?") or x.endswith("???"):
				note = "booming question"
			if "!" in x:
				note = "ROAR, furious"
			if x.endswith("...") or x.endswith("--") or x.endswith("---"):
				note += ", trail off"
			if "SSS" in x:
				note += ", hiss the S"
			mon.append((tag, x, note))
	monster.append((title, mon))

# ---- write csv + markdown (full dub, two voices)
VOICE = {  # suggested casting: A = the lower voice, B = the higher voice
	"Girl": "B", "Mom": "B", "Dad": "A", "Old man": "A", "Doctor": "A", "Guard": "A", "Pete": "B", "Ben": "A",
	"Lucy": "B", "Max": "A", "Ivy": "B", "Sam": "B", "Eric": "B", "Sister": "B",
}
ORDER = ["Girl", "Mom", "Dad", "Old man", "Doctor", "Guard", "Pete", "Ben", "Lucy", "Max", "Ivy", "Sam", "Eric", "Sister"]
NAME = {"Girl": "Alice (the girl)"}
csv_rows = []
body = []
B = body.append
count = {}

for who in ORDER:
	code, slug, how, palette, semi, formant, fx = CHARS[who]
	lst, dups = [], []
	for r in rows.get(who, []):  # the same words twice: record once, reuse
		(dups if any(u[3] == r[3] for u in lst) else lst).append(r)
	count[who] = len(lst)
	B("---\n\n## %s — %d lines · voice %s\n" % (NAME.get(who, who), len(lst), VOICE[who]))
	B("**Character:** %s\n" % how)
	if who == "Old man":
		nums = [str(k + 1) for k, r in enumerate(lst) if r[1] == "overhear" and r[2] in (1, 2)]
		B("> Lines #%s in `OM-1` are already recorded. Skip them if the same person voices the old man; "
		  "otherwise record them too, so he sounds the same everywhere.\n" % " and #".join(nums))
	n_memo = -(-len(lst) // 14)  # memos of at most 14 lines, evenly sized
	for m in range(n_memo):
		part = lst[len(lst) * m // n_memo:len(lst) * (m + 1) // n_memo]
		block = "%s-%d" % (code, m + 1)
		B("### Memo `%s`\n" % block)
		for j, (act, key, i, text, note, sound) in enumerate(part, 1):
			B("%d. “%s”  \n   *%s*" % (j, text, note))
			csv_rows.append((block, j, who, act, key, i, text, sound))
		B("")
	for act, key, i, text, note, sound in dups:
		src = next(c for c in csv_rows if c[2] == who and c[6] == text)
		csv_rows.append((src[0], src[1], who, act, key, i, text, src[7]))

CROWD = [("What happened?", "confused neighbour, from a doorway"), ("What was all the noise?", "worried, calling out"),
		 ("(8 s of murmuring: \"is everyone okay?\", \"I heard screaming\", \"go back inside\"…)", "background crowd, not too loud")]
B("---\n\n## Crowd (good ending) — both voices\n")
B("Voice A records memo `CR-1`, voice B records memo `CR-2`: the same 3 lines. They get layered into a crowd.\n")
for v, block in (("A", "CR-1"), ("B", "CR-2")):
	B("### Memo `%s` (voice %s)\n" % (block, v))
	for j, (text, note) in enumerate(CROWD, 1):
		B("%d. “%s”  \n   *%s*" % (j, text, note))
		csv_rows.append((block, j, "Crowd", "cut", "good", j, text, "characters/crowd/cutscene_good_%s_%d" % (v.lower(), j)))
	B("")

n_mon = sum(len(m) for _, m in monster)
B("---\n\n## MONSTER — %d lines · voice A (the deepest voice you have)\n" % n_mon)
B("**Character:** the thing in the basement. Ancient, patient, hungry. As low and slow as you can do comfortably, every "
  "word heavy, breathy, almost a whisper that fills the room. It gets pitched down and given an echo afterwards, so "
  "**keep it clean and slow, don't force a growl**. Stretch the hissing S (*LIVESSS*). The garbled lines are an "
  "inhuman screech or growl with no words.\n")
groups = []  # one memo per meeting (its parts as sub-headings), the endings together
for title, mon in monster:
	g = "Endings" if title.endswith("ending") else title.split(" (")[0]
	if not groups or groups[-1][0] != g:
		groups.append((g, []))
	groups[-1][1].append((title, mon))
for b, (g, parts) in enumerate(groups, 1):
	block = "MN-%d" % b
	B("### Memo `%s` — %s\n" % (block, g))
	j = 0
	for title, mon in parts:
		if len(parts) > 1:
			sub = title[len(g):].strip() or "start"
			B("**%s**\n" % (sub if g != "Endings" else title))
		for k, (tag, text, note) in enumerate(mon, 1):
			j += 1
			B("%d. %s  \n   *%s*" % (j, text, note))
			csv_rows.append((block, j, "Monster", "monologue", tag, k, text, "characters/monster/%s_%d" % (tag, k)))
		B("")
n_mon_memos = len(groups)

memos = sorted({r[0] for r in csv_rows}, key=lambda m: [x for x in csv_rows if x[0] == m][0] and csv_rows.index(next(x for x in csv_rows if x[0] == m)))
lines_a = sum(count[w] for w in ORDER if VOICE[w] == "A") + n_mon + len(CROWD)
lines_b = sum(count[w] for w in ORDER if VOICE[w] == "B") + len(CROWD)

md = []
P = md.append
P("# Voice recording sheet — She will be ok…\n")
P("**Everything is fully dubbed**, by two people: **voice A** (the lower voice) and **voice B** (the higher voice). "
  "Each block below is **one Voice Memo**. %d memos in total. Voice A has about %d lines (the monster is %d of them), voice B has about %d.\n"
  % (len(memos), lines_a, n_mon, lines_b))
P("## Who records what\n")
P("A suggestion. Swap characters between you as you like, but **one character is always the same person**. Write down who did what.\n")
P("| Character | Lines | Memos | Voice |\n|---|---|---|---|")
for who in ORDER:
	ms = sorted({r[0] for r in csv_rows if r[2] == who}, key=lambda m: int(m.split("-")[1]))
	P("| %s | %d | %s | %s |" % (NAME.get(who, who), count[who], ", ".join("`%s`" % m for m in ms), VOICE[who]))
P("| Monster | %d | `MN-1` … `MN-%d` | A |" % (n_mon, n_mon_memos))
P("| Crowd | 3 + 3 | `CR-1`, `CR-2` | A and B |\n")

P("## How to save the recordings (so Claude can process them)\n")
P("1. **One memo per block, named exactly like the block code**: `GI-1`, `OM-2`, `MN-7`… (in Voice Memos, tap the memo's title to rename it).")
P("2. Inside a memo: **3 s of silence first**, then the lines **in the order of the sheet**, with **3 s of silence between lines** "
  "(count \"one, two, three\" in your head). **Don't talk between lines**, not even \"okay\". That's how the memo gets cut into lines.")
P("3. Pauses **inside** a line (the \"…\") stay **short, under 1 s**, or the line gets cut in two.")
P("4. **Flubbed a line?** Stay silent 3 s and say the whole line again. Afterwards add `x` + the line number to the memo's name, "
  "e.g. `GI-1 x4` (several: `GI-1 x4 x9`). The last take of that line is used.")
P("5. **A whole memo went wrong?** Record it again as `GI-1 v2`. The highest `v` is used.")
P("6. **Don't trim, enhance or edit anything** in Voice Memos. Send the original.")
P("7. **Getting them to the PC** (AirDrop doesn't work with Windows): select the memos → *Share* → *Save to Files* → a folder in "
  "iCloud Drive / OneDrive / Google Drive (or *Share* → Mail to yourself). Each one comes out as `GI-1.m4a`. "
  "Put **all of them, from both of you, in one folder** on the PC, e.g. `Desktop\\voice_raw\\`. **Not in the game folder**, "
  "and tell Claude the path. An Android phone or other recorder is fine too: same names, any format (m4a, wav, mp3).\n")
P("Claude then cuts every memo at the silences, checks it has the right number of lines (and tells you which memo doesn't), "
  "names each line from `lines.csv`, cleans it up (noise, EQ, loudness) and puts it in the game.\n")

P("## Before you start (iPhone)\n")
P("- **Settings → Apps → Voice Memos → Audio Quality → Lossless.** Turn **Stereo** off if you have that switch.")
P("- **Airplane mode + Do Not Disturb**, so nothing buzzes mid-take.")
P("- **Room:** small and soft: a wardrobe full of clothes, a bed with a duvet over your head, a sofa corner with pillows. "
  "Turn off fans, heaters, the fridge, close the windows. **Both of you use the same spot and setup**, so the voices match.")
P("- **Phone on a table or a stack of books, not in your hand.** Bottom edge (the mic) toward your mouth, **15–20 cm** "
  "away, a little to the side so p/b don't pop. Same distance for every line.")
P("- **Shouts and screams:** lean back to ~40 cm instead of getting closer. **Whispers:** come in to ~10 cm.")
P("- Water nearby; no milk or coffee right before. Warm up: hum, lip trills, a few yawns. Take breaks between characters.\n")
P("## Acting\n")
P("- Read the line's note (in *italics*) before you say it. Questions go up at the end, \"…\" means hesitant or trailing off, CAPS words are stressed or shouted.")
P("- Real sounds are part of the line: **whistle, gasp, scream, giggle, sigh**.")
P("- Short and natural beats theatrical. If a take feels off, just do it again (step 4).\n")
md += body
P("---\n\n## Not recorded\n")
P("- **Buddy:** the dog barks already exist. **Snoring** (the guard, the doctor) and the **sister's scream** already exist.")
P("- Hint and narration lines in parentheses (on-screen only).")
P("- A line that appears twice (Alice's \"You're not a shadow…\") is recorded once.\n")

import os
os.makedirs(OUT, exist_ok=True)
open(OUT + "recording_script.md", "w", encoding="utf-8", newline="\n").write("\n".join(md))
with open(OUT + "lines.csv", "w", encoding="utf-8", newline="") as f:
	w = csv.writer(f)
	w.writerow(["memo", "n", "who", "act", "key", "line", "text", "sound"])
	w.writerows(csv_rows)
print(len(memos), "memos;", "A", lines_a, "B", lines_b, {k: v for k, v in count.items()})
