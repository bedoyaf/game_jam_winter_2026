"""Cut voice memos at their silences and build review/index.html to check every piece against the script.

Usage (repo root): python sandbox/jakub/voice/review_build.py
Recordings: RECORDINGS below (memo file -> the sheet's memos it contains, silence settings).
Output: sandbox/jakub/voice/review/ (pieces as mp3 + index.html; a .gdignore keeps Godot out).
"""
import csv, json, os, re, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
REVIEW = os.path.join(HERE, "review")
SRC = "content/sfx/characters/monster"
# file -> (memos from lines.csv it contains, in order, "MEMO:key" = only that part of a memo;
#          silence threshold dB; min gap s)
RECORDINGS = {
	"MN-1.m4a": (["MN-1", "MN-2"], -35, 1.6),
	"MN-3.m4a": (["MN-3", "MN-4", "MN-5"], -35, 1.6),
	"MN-6.m4a": (["MN-6"], -35, 1.6),
	"MN-7a.m4a": (["MN-7:good_ending"], -35, 1.6),
	"MN-7.m4a": (["MN-7:neutral_ending", "MN-7:bad_ending"], -35, 1.2),
}
PAD_IN, PAD_OUT, MIN_LEN = 0.15, 0.3, 0.35


def segments(path, noise_db, min_sil):
	out = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-af",
						  "pan=mono|c0=0.5*c0+0.5*c1,highpass=f=80,silencedetect=n=%ddB:d=%.2f" % (noise_db, min_sil),
						  "-f", "null", "-"], capture_output=True, text=True).stderr
	h, m, s = re.search(r"Duration: (\d+):(\d+):([\d.]+)", out).groups()
	dur = int(h) * 3600 + int(m) * 60 + float(s)
	starts = [float(x) for x in re.findall(r"silence_start: ([\d.]+)", out)]
	ends = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", out)]
	segs, t = [], 0.0
	for i, st in enumerate(starts):
		if st - t >= MIN_LEN:
			segs.append((t, st))
		t = ends[i] if i < len(ends) else dur
	if dur - t >= MIN_LEN:
		segs.append((t, dur))
	return segs, dur


lines = list(csv.DictReader(open(os.path.join(HERE, "lines.csv"), encoding="utf-8")))
os.makedirs(os.path.join(REVIEW, "pieces"), exist_ok=True)
open(os.path.join(REVIEW, ".gdignore"), "w").close()
data = []
for name, (memos, db, gap) in RECORDINGS.items():
	path = os.path.join(SRC, name)
	segs, dur = segments(path, db, gap)
	stem = name.rsplit(".", 1)[0]
	pieces = []
	for k, (a, b) in enumerate(segs, 1):
		a2, b2 = max(0.0, a - PAD_IN), min(dur, b + PAD_OUT)
		rel = "pieces/%s_%02d.mp3" % (stem, k)
		subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", path, "-ss", "%.3f" % a2,
						"-to", "%.3f" % b2, "-ac", "1", "-b:a", "128k", os.path.join(REVIEW, rel)], check=True)
		pieces.append({"src": rel, "start": round(a2, 2), "end": round(b2, 2)})
	expected = [{"memo": r["memo"], "n": int(r["n"]), "text": r["text"], "sound": r["sound"]}
				for spec in memos for r in lines
				if r["memo"] == spec.split(":")[0] and (":" not in spec or r["key"] == spec.split(":")[1])]
	seen, uniq = set(), []
	for e in expected:  # lines.csv repeats shared lines; keep one per memo line
		if (e["memo"], e["n"]) not in seen:
			seen.add((e["memo"], e["n"]))
			uniq.append(e)
	data.append({"file": name, "pieces": pieces, "lines": uniq})
	print("%s: %d pieces, %d lines" % (name, len(pieces), len(uniq)))

html = open(os.path.join(HERE, "review_template.html"), encoding="utf-8").read()
open(os.path.join(REVIEW, "index.html"), "w", encoding="utf-8").write(
	html.replace("/*DATA*/null", json.dumps(data, ensure_ascii=False)))
print("wrote", os.path.join(REVIEW, "index.html"))
