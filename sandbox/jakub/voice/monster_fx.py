"""The monster's voice effect: cleanup + a slightly lower, darker voice with a sub-octave layer, a little grit and
a cold echo. Still has to be easy to understand.

  python sandbox/jakub/voice/monster_fx.py compare      -> review/fx.html (sample lines x every preset)
Used by the final export too (render(src, start, end, preset, out)).
"""
import os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = "content/sfx/characters/monster"

# pitch: main voice (ratio, 0.89 = -2 semitones); sub: level of the voice an octave down; drive: soft-clip grit;
# wobble: tremolo depth; echo: (delays ms, decays)
PRESETS = {
	"light":  dict(pitch=0.891, sub=0.22, drive=1.0, wobble=0.0, chorus=False, echo=("45|95", "0.18|0.10")),
	"medium": dict(pitch=0.841, sub=0.35, drive=1.8, wobble=0.0, chorus=True, echo=("50|110|190", "0.24|0.15|0.08")),
	"strong": dict(pitch=0.794, sub=0.5, drive=2.6, wobble=0.12, chorus=True, echo=("60|130|230", "0.3|0.2|0.12")),
}


def graph(p):
	g = ("[0:a]pan=mono|c0=0.5*c0+0.5*c1,highpass=f=80,"
		 "acompressor=threshold=-22dB:ratio=3:attack=6:release=90:makeup=1.5,asplit=2[a][b];"
		 "[a]rubberband=pitch=%.3f:formant=shifted:pitchq=quality[m];"
		 "[b]rubberband=pitch=0.5:pitchq=quality,lowpass=f=1600,volume=%.2f[s];"
		 "[m][s]amix=inputs=2:normalize=0" % (p["pitch"], p["sub"]))
	if p["chorus"]:
		g += ",chorus=0.7:0.9:40|55:0.25|0.2:0.3|0.25:1.5|1.1"
	if p["drive"] > 1.0:
		g += ",volume=%.2f,asoftclip=type=tanh,volume=%.2f" % (p["drive"], 1.0 / p["drive"])
	if p["wobble"]:
		g += ",tremolo=f=6:d=%.2f" % p["wobble"]
	g += (",equalizer=f=3000:t=q:w=1.2:g=2,aecho=0.85:0.8:%s:%s,"  # presence keeps the words clear
		  "loudnorm=I=-16:TP=-1.5:LRA=9,afade=t=in:d=0.03,areverse,afade=t=in:d=0.25,areverse,aresample=48000[out]"
		  % p["echo"])
	return g


def render(src, start, end, preset, out):
	"""Cut src (an m4a) from start to end (seconds), apply the preset, write out (.ogg/.mp3)."""
	codec = ["-c:a", "libvorbis", "-q:a", "6"] if out.endswith(".ogg") else ["-b:a", "160k"]
	subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", "%.3f" % start, "-to", "%.3f" % end,
					"-i", src, "-filter_complex", graph(PRESETS[preset]), "-map", "[out]", "-ac", "1"] + codec + [out],
				   check=True)


SAMPLES = [  # (file, start, end, text) — taken from the review split
	("MN-1.m4a", 20.51, 23.46, "WHO DARES APPROACH?"),
	("MN-1.m4a", 151.61, 155.27, "AND SISTER LIVESSS."),
	("MN-3.m4a", 8.56, 13.07, "SO MUCH SOUL IN THIS BOOK"),
	("MN-3.m4a", 225.21, 228.32, "I CRAVE BLOOD..."),
	("MN-7a.m4a", 33.92, 36.57, "YOU SHALL DIE"),
]

if __name__ == "__main__" and sys.argv[1:] == ["compare"]:
	fx = os.path.join(HERE, "review", "fx")
	os.makedirs(fx, exist_ok=True)
	rows = []
	for k, (f, a, b, text) in enumerate(SAMPLES, 1):
		cells = []
		orig = "fx/%02d_original.mp3" % k
		subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", str(a), "-to", str(b), "-i",
						os.path.join(SRC, f), "-af", "pan=mono|c0=0.5*c0+0.5*c1,highpass=f=80,acompressor=threshold=-22dB:ratio=3:attack=6:release=90:makeup=1.5,loudnorm=I=-16:TP=-1.5:LRA=9",  # as loud as the rest
						"-ac", "1", "-b:a", "160k", os.path.join(HERE, "review", orig)], check=True)
		cells.append(orig)
		for name in PRESETS:
			rel = "fx/%02d_%s.mp3" % (k, name)
			render(os.path.join(SRC, f), a, b, name, os.path.join(HERE, "review", rel))
			cells.append(rel)
		rows.append((text, cells))
		print("rendered", text)
	head = "".join("<th>%s</th>" % h for h in ["Line", "original"] + list(PRESETS))
	body = "".join("<tr><td>“%s”</td>%s</tr>" % (t, "".join(
		'<td><button onclick="p(this,\'%s\')">▶</button></td>' % c for c in cells)) for t, cells in rows)
	open(os.path.join(HERE, "review", "fx.html"), "w", encoding="utf-8").write("""<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>Monster voice FX</title><style>
body{font:15px system-ui;background:#16161a;color:#e6e6ea;padding:20px} table{border-collapse:collapse}
td,th{border:1px solid #2c2c35;padding:8px 14px;text-align:center} td:first-child{text-align:left;font-weight:600}
button{width:52px;height:34px;border-radius:6px;border:1px solid #2c2c35;background:#2a2a33;color:#e6e6ea;font-size:16px;cursor:pointer}
button.on{background:#7c8cff} a{color:#7c8cff}</style></head><body>
<h2>Monster voice: how much effect?</h2><p>Same takes, three strengths. Pick the one that's spooky but still easy to understand.
<a href="index.html">← back to the review</a></p>
<table><tr>%s</tr>%s</table>
<script>const a=new Audio();let cur=null;
function p(b,s){if(cur===b&&!a.paused){a.pause();return}a.src=s;a.play();document.querySelectorAll('button').forEach(x=>x.classList.remove('on'));cur=b;b.classList.add('on')}
a.onended=a.onpause=()=>cur&&cur.classList.remove('on');</script></body></html>""" % (head, body))
	print("wrote review/fx.html")
