"""Final monster voice clips: every reviewed piece (review/index.html, cut by review_build.py) re-cut from the
original memo, run through monster_fx.py's preset, saved as content/sfx/characters/monster/<name>.ogg, plus
voices.json = {bubble text: sound name} for the basement (and act 3) to look up.

  python sandbox/jakub/voice/monster_export.py [preset=strong] [skip=MN-3.m4a:12,MN-7.m4a:3]
skip = pieces marked "bad take" in the review (file:piece), left out so the bubble stays silent.
"""
import json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from monster_fx import render, SRC, HERE

args = dict(a.split("=", 1) for a in sys.argv[1:])
preset = args.get("preset", "strong")
skip = set(args.get("skip", "").split(",")) - {""}
html = open(os.path.join(HERE, "review", "index.html"), encoding="utf-8").read()
data = json.loads(re.search(r"const DATA = (\[.*?\]);\n", html, re.S).group(1))
lines = {(r["memo"], r["n"]): r for r in __import__("csv").DictReader(open(os.path.join(HERE, "lines.csv"), encoding="utf-8"))}


def short(key):
	"""lines.csv key -> short file stem: park, m1, m2_real, m2_fake, m2_after, m5_before, good, neutral, bad."""
	if key == "park" or key.endswith("_ending"):
		return key.replace("_ending", "")
	m = re.match(r"meeting_(\d+)_.*?(before|right|fake|after)?_?(?:the_)?(?:item)?$", key)
	part = {"right": "real", "fake": "fake", "after": "after", "before": "before"}.get(m.group(2) or "", "")
	return "m" + m.group(1) + ("_" + part if part else "")


voices, count = {}, {}
for rec in data:
	if len(rec["pieces"]) != len(rec["lines"]):
		sys.exit("%s: %d pieces for %d lines, review it first" % (rec["file"], len(rec["pieces"]), len(rec["lines"])))
	for k, (p, l) in enumerate(zip(rec["pieces"], rec["lines"]), 1):
		if "%s:%d" % (rec["file"], k) in skip:
			continue
		stem = short(lines[(l["memo"], str(l["n"]))]["key"])
		count[stem] = count.get(stem, 0) + 1
		name = "%s_%02d" % (stem, count[stem])
		render(os.path.join(SRC, rec["file"]), p["start"], p["end"], preset, os.path.join(SRC, name + ".ogg"))
		voices.setdefault(l["text"], "characters/monster/" + name)  # same words twice: the first take
		print(name, "<-", rec["file"], k, l["text"])
json.dump(voices, open(os.path.join(SRC, "voices.json"), "w", encoding="utf-8"), ensure_ascii=False, indent="\t")
print(len(voices), "bubble texts ->", sum(count.values()), "clips")
