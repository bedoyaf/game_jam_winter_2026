"""Tiny local server for the dialogue editor (dev tool, not part of the game).

Run from the repo root:   python sandbox/jakub/dialogue_editor/serve.py
Then open:                http://localhost:8765            (2D acts: content/dialogue/*.json)
                          http://localhost:8765/basement   (shoggoth: content/cellar/shoggoth_monologue.tres)

The JSON files keep their hand-written layout (tabs, one line per dialogue line, a blank line before
each "_" note, the file's line endings). In the .tres only the text lines are rewritten (meeting
titles, items, bubbles, endings); everything else stays byte for byte.
"""
import http.server
import json
import pathlib
import re
import sys

PORT = 8765
HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
DIALOGUE = ROOT / "content" / "dialogue"
NAME = re.compile(r"^[a-z0-9_]+\.json$")
MONOLOGUE = ROOT / "content" / "cellar" / "shoggoth_monologue.tres"
MEETING_TEXT = ["title", "item_real", "item_fake"]
MEETING_LISTS = ["before", "if_real", "if_fake", "after"]
ENDINGS = ["good_ending", "neutral_ending", "bad_ending"]


def _dump(v) -> str:
	return json.dumps(v, ensure_ascii=False)


def format_dialogue(data: dict) -> str:
	"""The same layout as the hand-written files."""
	out = ["{"]
	items = list(data.items())
	for i, (key, value) in enumerate(items):
		comma = "," if i < len(items) - 1 else ""
		if key.startswith("_") and i > 0:
			out.append("")
		if not isinstance(value, dict):
			out.append(f"\t{_dump(key)}: {_dump(value)}{comma}")
			continue
		out.append(f"\t{_dump(key)}: {{")
		fields = list(value.items())
		for j, (field, v) in enumerate(fields):
			c = "," if j < len(fields) - 1 else ""
			if field == "lines" and isinstance(v, list) and len(v) > 1:
				out.append('\t\t"lines": [')
				for n, line in enumerate(v):
					out.append(f"\t\t\t{_dump(line)}{',' if n < len(v) - 1 else ''}")
				out.append(f"\t\t]{c}")
			else:
				out.append(f"\t\t{_dump(field)}: {_dump(v)}{c}")
		out.append(f"\t}}{comma}")
	out.append("}")
	return "\n".join(out) + "\n"


def _path(name: str) -> pathlib.Path:
	if not NAME.match(name):
		raise ValueError("bad file name")
	return DIALOGUE / name


# ---------------------------------------------------------------- shoggoth monologue (.tres)

_STR = re.compile(r'"((?:[^"\\]|\\.)*)"')
_UNESCAPE = {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"', "'": "'"}


def _unescape(s: str) -> str:
	return re.sub(r"\\(.)", lambda m: _UNESCAPE.get(m.group(1), m.group(1)), s)


def _escape(s: str, multiline: bool = False) -> str:
	"""Godot's c_escape (PackedStringArray items) or c_escape_multiline (plain String)."""
	s = s.replace("\\", "\\\\").replace('"', '\\"')
	if not multiline:
		s = s.replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t").replace("'", "\\'")
	return s


def _sections(lines: list) -> dict:
	"""Section id ("[resource]" or a sub_resource id) -> (first line, end line) of its properties."""
	out, cur, start = {}, None, 0
	for i, line in enumerate(lines + ["["]):
		if line.startswith("["):
			if cur is not None:
				out[cur] = (start, i)
			m = re.match(r'\[sub_resource .*id="([^"]+)"', line)
			cur = m.group(1) if m else ("resource" if line.startswith("[resource]") else None)
			start = i + 1
	return out


def _props(lines: list, span: tuple) -> dict:
	props = {}
	for i in range(*span):
		m = re.match(r"^([A-Za-z_/0-9]+) = (.*)$", lines[i])
		if m:
			props[m.group(1)] = (i, m.group(2))
	return props


def _strings(value: str) -> list:
	return [_unescape(x) for x in _STR.findall(value)]


def read_monologue() -> dict:
	lines = MONOLOGUE.read_text(encoding="utf-8").split("\n")
	secs = _sections(lines)
	root = _props(lines, secs["resource"])
	ids = lambda key: re.findall(r'SubResource\("([^"]+)"\)', root.get(key, (0, ""))[1])
	meetings = []
	for mid in ids("meetings"):
		p = _props(lines, secs[mid])
		m = {"id": mid}
		for k in MEETING_TEXT:
			m[k] = _strings(p[k][1])[0] if k in p else ""
		for k in MEETING_LISTS:
			m[k] = _strings(p[k][1]) if k in p else []
		meetings.append(m)
	effects = []
	for eid in ids("effects"):
		p = _props(lines, secs[eid])
		effects.append({"tag": _strings(p["tag"][1])[0], "permanent": p.get("permanent", (0, "false"))[1] == "true"})
	data = {"meetings": meetings, "effects": effects,
			"good_min_fakes": int(root.get("good_min_fakes", (0, "4"))[1]),
			"bad_max_fakes": int(root.get("bad_max_fakes", (0, "0"))[1])}
	for k in ENDINGS:
		data[k] = _strings(root[k][1]) if k in root else []
	return data


def write_monologue(data: dict) -> None:
	lines = MONOLOGUE.read_text(encoding="utf-8").split("\n")

	def put(section: str, key: str, value: str, empty: bool) -> None:
		secs = _sections(lines)
		start, end = secs[section]
		p = _props(lines, (start, end))
		if key in p:
			lines[p[key][0]] = f"{key} = {value}"
		elif not empty:  # Godot leaves defaults out; add the property at the end of its section
			at = end
			while at > start and lines[at - 1].strip() == "":
				at -= 1
			lines.insert(at, f"{key} = {value}")

	def packed(items: list) -> str:
		return "PackedStringArray(" + ", ".join(f'"{_escape(str(x))}"' for x in items) + ")"

	for m in data["meetings"]:
		for k in MEETING_TEXT:
			put(m["id"], k, f'"{_escape(str(m[k]), True)}"', m[k] == "")
		for k in MEETING_LISTS:
			put(m["id"], k, packed(m[k]), not m[k])
	for k in ENDINGS:
		put("resource", k, packed(data[k]), not data[k])
	MONOLOGUE.write_text("\n".join(lines), encoding="utf-8", newline="")


class Handler(http.server.BaseHTTPRequestHandler):
	def _send(self, code: int, body: bytes, kind: str = "application/json") -> None:
		self.send_response(code)
		self.send_header("Content-Type", kind + "; charset=utf-8")
		self.send_header("Cache-Control", "no-store")
		self.end_headers()
		self.wfile.write(body)

	def _name(self) -> str:
		m = re.search(r"[?&]name=([^&]+)", self.path)
		return m.group(1) if m else ""

	def do_GET(self) -> None:
		try:
			if self.path in ("/", "/index.html"):
				self._send(200, (HERE / "index.html").read_bytes(), "text/html")
			elif self.path in ("/basement", "/basement.html"):
				self._send(200, (HERE / "basement.html").read_bytes(), "text/html")
			elif self.path == "/api/monologue":
				self._send(200, _dump(read_monologue()).encode())
			elif self.path == "/api/files":
				names = sorted(p.name for p in DIALOGUE.glob("*.json"))
				self._send(200, _dump(names).encode())
			elif self.path.startswith("/api/file"):
				self._send(200, _path(self._name()).read_bytes())
			else:
				self._send(404, b'{"error": "not found"}')
		except Exception as e:  # report to the page instead of crashing
			self._send(400, _dump({"error": str(e)}).encode())

	def do_POST(self) -> None:
		if self.path == "/api/monologue":
			try:
				body = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode("utf-8")
				write_monologue(json.loads(body))
				self._send(200, b'{"ok": true}')
			except Exception as e:
				self._send(400, _dump({"error": str(e)}).encode())
			return
		try:
			path = _path(self._name())
			body = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode("utf-8")
			data = json.loads(body)
			if not isinstance(data, dict):
				raise ValueError("expected a JSON object")
			text = format_dialogue(data)
			if path.exists() and b"\r\n" in path.read_bytes():
				text = text.replace("\n", "\r\n")
			path.write_bytes(text.encode("utf-8"))
			self._send(200, b'{"ok": true}')
		except Exception as e:
			self._send(400, _dump({"error": str(e)}).encode())

	def log_message(self, *args) -> None:
		pass


if __name__ == "__main__":
	if "--check" in sys.argv:  # round-trip every file through the formatter, print the differences
		for p in sorted(DIALOGUE.glob("*.json")):
			old = p.read_text(encoding="utf-8").replace("\r\n", "\n")
			new = format_dialogue(json.loads(old))
			print(p.name, "same" if old == new else "DIFFERENT")
		before = MONOLOGUE.read_bytes()
		write_monologue(read_monologue())
		after = MONOLOGUE.read_bytes()
		MONOLOGUE.write_bytes(before)
		print(MONOLOGUE.name, "same" if before == after else "DIFFERENT")
		sys.exit(0)
	print(f"Dialogue editor: http://localhost:{PORT}  (Ctrl+C to stop)")
	http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
