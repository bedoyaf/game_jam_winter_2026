extends Control
## Text-only playtest of the shoggoth's monologue (Martin's sandbox): the same
## content/cellar/shoggoth_monologue.tres as the cellar, without any 3D or
## animation. Click through the bubbles, pick the real or the fake item at each
## hand-over, and continue meeting after meeting into the ending. The side panel
## jumps to any meeting and sets the real/fake choices; the history shows
## everything read so far, including effect tags as grey notes.
## Keys: Space / Enter / click = next, R = restart, 1-9 = jump to that meeting.

@export var monologue: ShoggothMonologue = preload("res://content/cellar/shoggoth_monologue.tres")

enum Phase { BEFORE, CHOICE, AFTER, DONE }

var _meeting := 0  # 0-based
var _brought_real: Array[bool] = []
var _sequence := {}
var _phase := Phase.BEFORE
var _bubbles := PackedStringArray()
var _index := 0

var _title: Label
var _status: Label
var _history: RichTextLabel
var _text: Label
var _next: Button
var _real_button: Button
var _fake_button: Button
var _continue: Button
var _checks: Array[CheckBox] = []  # one per meeting with an item (null otherwise)


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in monologue.meetings.size():
		_brought_real.append(true)
	_build_ui()
	_start_meeting(0)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		if key.keycode == KEY_R:
			_restart()
		elif key.keycode >= KEY_1 and key.keycode <= KEY_9 and key.keycode - KEY_1 < monologue.meetings.size():
			_start_meeting(key.keycode - KEY_1)
	if event.is_action_pressed("ui_accept") and _next.visible:
		_advance()
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _next.visible:
		_advance()


func _restart() -> void:
	for i in _brought_real.size():
		_brought_real[i] = true
	_history.clear()
	_start_meeting(0)


func _start_meeting(index: int) -> void:
	_meeting = index
	_sequence = monologue.sequence(_meeting, _brought_real)
	_title.text = _sequence.title
	_history.append_text("\n[b][color=#e8c070]— %s —[/color][/b]\n" % _sequence.title)
	_play(Phase.BEFORE, _sequence.before)
	_refresh_status()


## Plays a list of bubbles; tag-only bubbles are noted in the history and skipped.
func _play(phase: Phase, bubbles: PackedStringArray) -> void:
	_phase = phase
	_bubbles = bubbles
	_index = -1
	_show_buttons()
	_advance()


func _advance() -> void:
	_index += 1
	while _index < _bubbles.size():
		var parsed := ShoggothMonologue.parse_bubble(_bubbles[_index])
		var notes := PackedStringArray()
		for t: String in parsed.ends:
			notes.append("−" + t)
		for t: String in parsed.starts:
			var e := monologue.find_effect(t)
			notes.append(("+%s" % t) if e else ("+%s (UNKNOWN EFFECT)" % t))
		var note := ("  [color=#7a7a7a][%s][/color]" % ", ".join(notes)) if not notes.is_empty() else ""
		if parsed.text == "":
			_history.append_text(note.strip_edges() + "\n")
			_index += 1
			continue
		_text.text = parsed.text
		_history.append_text("%s%s\n" % [parsed.text, note])
		_show_buttons()
		return
	_bubbles_done()


func _bubbles_done() -> void:
	if _phase == Phase.BEFORE and monologue.meetings[_meeting].has_item():
		_phase = Phase.CHOICE
		var m := monologue.meetings[_meeting]
		_text.text = "(hand over the item)"
		_real_button.text = "Sacrifice the %s (real)" % m.item_real
		_fake_button.text = "Sacrifice the %s (fake)" % m.item_fake
	elif _phase == Phase.BEFORE:
		_play(Phase.AFTER, _sequence.after)  # no item: straight on
		return
	else:
		_phase = Phase.DONE
		if _sequence.ending != ShoggothMonologue.Ending.NONE:
			var ending: String = ShoggothMonologue.Ending.keys()[_sequence.ending]
			_text.text = "THE END — %s ending (%d fakes)" % [ending.capitalize(), monologue.count_fakes(_brought_real)]
			_continue.text = "Restart (R)"
		else:
			_text.text = "(the shoggoth sinks back into the pit)"
			_continue.text = "Continue to meeting %d" % (_meeting + 2)
		_history.append_text("[color=#7a7a7a]%s[/color]\n" % _text.text)
	_show_buttons()


func _choose(real: bool) -> void:
	_brought_real[_meeting] = real
	_sequence = monologue.sequence(_meeting, _brought_real)  # branch + after/ending for this choice
	_history.append_text("[color=#9ad0ff]» you sacrifice the %s[/color]\n" % _sequence.item)
	_refresh_status()
	_play(Phase.AFTER, _sequence.after)


func _on_continue() -> void:
	if _sequence.ending != ShoggothMonologue.Ending.NONE:
		_restart()
	else:
		_start_meeting(_meeting + 1)


func _show_buttons() -> void:
	_next.visible = _phase == Phase.BEFORE or _phase == Phase.AFTER
	_real_button.visible = _phase == Phase.CHOICE
	_fake_button.visible = _phase == Phase.CHOICE
	_continue.visible = _phase == Phase.DONE
	await get_tree().process_frame
	_history.scroll_to_line(_history.get_line_count())


func _refresh_status() -> void:
	for i in _checks.size():
		if _checks[i]:
			_checks[i].set_pressed_no_signal(_brought_real[i])
	var fakes := monologue.count_fakes(_brought_real)
	var ending: String = ShoggothMonologue.Ending.keys()[monologue.ending_for(fakes)]
	_status.text = "Fakes so far: %d  →  %s ending" % [fakes, ending.capitalize()]


# --- UI ------------------------------------------------------------------------

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_top = 24
	root.offset_right = -24
	root.offset_bottom = -24
	root.add_theme_constant_override("separation", 24)
	add_child(root)

	# Side panel: jump to a meeting, set what was brought, see the ending.
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 320
	side.add_theme_constant_override("separation", 8)
	root.add_child(side)
	side.add_child(_label("MONOLOGUE PLAYTEST", 22, Color(0.9, 0.75, 0.45)))
	side.add_child(_label("Jump to meeting (keys 1–%d, R = restart):" % monologue.meetings.size(), 14, Color(0.7, 0.7, 0.7)))
	var jumps := HBoxContainer.new()
	side.add_child(jumps)
	for i in monologue.meetings.size():
		var b := Button.new()
		b.text = str(i + 1)
		b.custom_minimum_size = Vector2(44, 36)
		b.pressed.connect(_start_meeting.bind(i))
		jumps.add_child(b)
	var restart := Button.new()
	restart.text = "Restart"
	restart.pressed.connect(_restart)
	jumps.add_child(restart)
	side.add_child(_label("What you brought (checked = real):", 14, Color(0.7, 0.7, 0.7)))
	for i in monologue.meetings.size():
		var m := monologue.meetings[i]
		if not m.has_item():
			_checks.append(null)
			continue
		var check := CheckBox.new()
		check.text = "%d: real %s  (else %s)" % [i + 1, m.item_real, m.item_fake]
		check.button_pressed = true
		check.focus_mode = Control.FOCUS_NONE
		check.toggled.connect(func(on: bool) -> void:
			_brought_real[i] = on
			_refresh_status())
		side.add_child(check)
		_checks.append(check)
	_status = _label("", 16, Color(0.95, 0.95, 0.95))
	side.add_child(_status)
	side.add_child(_label("Checkboxes only change meetings you jump to or replay; a choice made at a hand-over updates them.", 12, Color(0.55, 0.55, 0.55)))

	# Main column: history on top, the current bubble and buttons below.
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 12)
	root.add_child(main)
	_title = _label("", 20, Color(0.9, 0.75, 0.45))
	main.add_child(_title)
	_history = RichTextLabel.new()
	_history.bbcode_enabled = true
	_history.scroll_following = true
	_history.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history.add_theme_font_size_override("normal_font_size", 15)
	_history.add_theme_font_size_override("bold_font_size", 15)
	main.add_child(_history)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.85)
	sb.border_color = Color(0.55, 0.45, 0.1)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size.y = 150
	main.add_child(panel)
	_text = _label("", 28, Color(1.0, 0.85, 0.35))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_text)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 12)
	main.add_child(buttons)
	_real_button = _button("", func() -> void: _choose(true))
	_fake_button = _button("", func() -> void: _choose(false))
	_continue = _button("", _on_continue)
	_next = _button("Next ▸  (Space)", _advance)
	for b in [_real_button, _fake_button, _continue, _next]:
		buttons.add_child(b)


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 18)
	b.focus_mode = Control.FOCUS_NONE  # Space advances the dialogue, not a focused button
	b.pressed.connect(action)
	return b
