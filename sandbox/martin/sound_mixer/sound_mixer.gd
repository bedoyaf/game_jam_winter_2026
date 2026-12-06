extends Control
## Test bench for the basement's looping sound "channels": every channel loops
## at the same time, each with its own on/off box and intensity slider, so
## combinations can be tried by ear. Assign the loops in `channels` and press F6.
## "Copy values" puts the current mix on the clipboard (and prints it).

## The looping sounds, one channel each (named after the file).
@export var channels: Array[AudioStream] = []
## Starting intensity per channel (0-1), same order as `channels`. Missing = 0.5.
@export var start_volumes: PackedFloat32Array = []
## Seconds a slider change takes to reach its new volume (avoids clicks).
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time := 0.15

var _players: Array[AudioStreamPlayer] = []
var _targets: Array[float] = []  # wanted linear volume per channel, 0 when off
var _sliders: Array[HSlider] = []
var _toggles: Array[CheckBox] = []
var _master: HSlider
var _out: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var scroll := ScrollContainer.new()
	margin.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	var title := Label.new()
	title.text = "Basement sound channels"
	title.add_theme_font_size_override("font_size", 24)
	list.add_child(title)

	_master = _add_row(list, "MASTER", 1.0, false)[1]
	list.add_child(HSeparator.new())
	if channels.is_empty():
		var hint := Label.new()
		hint.text = "No channels yet: select the root node and add loops to `channels` in the Inspector."
		list.add_child(hint)

	for i in channels.size():
		var stream := channels[i]
		var start := start_volumes[i] if i < start_volumes.size() else 0.5
		var row := _add_row(list, _name_of(i), start, true)
		_toggles.append(row[0])
		_sliders.append(row[1])
		var p := AudioStreamPlayer.new()
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		p.stream = _looping(stream)
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
		_targets.append(0.0)

	list.add_child(HSeparator.new())
	var buttons := HBoxContainer.new()
	list.add_child(buttons)
	_add_button(buttons, "Restart all (in sync)", _restart)
	_add_button(buttons, "All off", func() -> void:
		for t in _toggles: t.button_pressed = false)
	_add_button(buttons, "All on", func() -> void:
		for t in _toggles: t.button_pressed = true)
	_add_button(buttons, "Copy values", _copy)
	_out = Label.new()
	_out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_out.modulate = Color(0.7, 0.7, 0.7)
	list.add_child(_out)
	_restart()


func _process(delta: float) -> void:
	var step := delta / fade_time if fade_time > 0.0 else 1.0
	for i in _players.size():
		var want := _sliders[i].value * _master.value if _toggles[i].button_pressed else 0.0
		_targets[i] = move_toward(_targets[i], want, step)
		_players[i].volume_db = linear_to_db(_targets[i]) if _targets[i] > 0.0001 else -80.0


## A copy of `stream` set to loop (the original resource is left alone).
func _looping(stream: AudioStream) -> AudioStream:
	if stream == null:
		return null
	var s := stream.duplicate() as AudioStream
	if s is AudioStreamWAV:
		var wav := s as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	elif "loop" in s:  # Ogg Vorbis, MP3
		s.set("loop", true)
	return s


## Starts every channel from the beginning at the same moment.
func _restart() -> void:
	for p in _players:
		if p.stream:
			p.play()


func _copy() -> void:
	var parts := PackedStringArray()
	for i in _players.size():
		var v := _sliders[i].value if _toggles[i].button_pressed else 0.0
		parts.append("%s %d%%" % [_name_of(i), roundi(v * 100.0)])
	var text := ", ".join(parts)
	DisplayServer.clipboard_set(text)
	print(text)
	_out.text = "Copied: " + text


func _name_of(i: int) -> String:
	var file := channels[i].resource_path.get_file().get_basename() if channels[i] else ""
	return file if file != "" else "channel %d" % (i + 1)


## One row: [on/off box,] name, slider 0-100 %, value. Returns [toggle, slider].
func _add_row(parent: Node, label: String, value: float, with_toggle: bool) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var toggle := CheckBox.new()
	toggle.button_pressed = true
	toggle.disabled = not with_toggle
	toggle.modulate.a = 1.0 if with_toggle else 0.0
	row.add_child(toggle)
	var name_label := Label.new()
	name_label.text = label
	name_label.custom_minimum_size.x = 220
	name_label.clip_text = true
	row.add_child(name_label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var value_label := Label.new()
	value_label.custom_minimum_size.x = 56
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	var show_value := func(v: float) -> void: value_label.text = "%d%%" % roundi(v * 100.0)
	show_value.call(value)
	slider.value_changed.connect(show_value)
	toggle.toggled.connect(func(on: bool) -> void: name_label.modulate.a = 1.0 if on else 0.4)
	return [toggle, slider]


func _add_button(parent: Node, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	parent.add_child(b)
