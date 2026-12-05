extends Control
## Demo of the shoggoth's sound moods: pick a mood and hear the channels
## crossfade, or drag the weight sliders to mix several moods at once. The
## meters show how loud each channel is right now. The sound itself is the
## `Soundscape` child, an instance of scenes/shoggoth_sound/shoggoth_soundscape.tscn;
## edit the moods there (select its root node), so the basement gets them too.

## Seconds a mood button takes to fade (the monologue's emotions use 1-3 s).
@export_range(0.1, 5.0, 0.1, "suffix:s") var fade_time := 1.5

@onready var _sound: Node = $Soundscape

var _weight_sliders := {}  # tag -> HSlider
var _meters: Array[ProgressBar] = []
var _meter_labels: Array[Label] = []


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.06, 0.07)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 48)
	margin.add_child(cols)

	# Left: moods.
	var left := _column(cols, "Moods")
	_add_button(left, "Default only (%s)" % _sound.default_mood.tag, func() -> void:
		for m in _sound.moods: _sound.fade_mood(m.tag, 0.0, fade_time))
	for m in _sound.moods:
		var row := HBoxContainer.new()
		left.add_child(row)
		var b := Button.new()
		b.text = m.tag
		b.custom_minimum_size.x = 130
		b.pressed.connect(func() -> void:
			for other in _sound.moods:
				_sound.fade_mood(other.tag, 1.0 if other == m else 0.0, fade_time))
		row.add_child(b)
		var s := _slider(row)
		s.value_changed.connect(func(v: float) -> void: _sound.set_mood_weight(m.tag, v))
		_weight_sliders[m.tag] = s
	var hint := Label.new()
	hint.text = "Button: fade to that mood alone.\nSlider: its weight. Several on = a blend."
	hint.modulate = Color(0.6, 0.6, 0.6)
	left.add_child(hint)
	left.add_child(HSeparator.new())
	var master_row := HBoxContainer.new()
	left.add_child(master_row)
	var ml := Label.new()
	ml.text = "Master"
	ml.custom_minimum_size.x = 130
	master_row.add_child(ml)
	var master := _slider(master_row)
	master.value = _sound.master
	master.value_changed.connect(func(v: float) -> void: _sound.master = v)
	_add_button(left, "Restart loops (in sync)", _sound.restart)

	# Right: channel meters.
	var right := _column(cols, "Channels (now)")
	for ch in _sound.channel_names():
		var row := HBoxContainer.new()
		right.add_child(row)
		var l := Label.new()
		l.text = ch
		l.custom_minimum_size.x = 160
		row.add_child(l)
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 18)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		var v := Label.new()
		v.custom_minimum_size.x = 56
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(v)
		_meters.append(bar)
		_meter_labels.append(v)


func _process(_delta: float) -> void:
	for tag: String in _weight_sliders:
		var s: HSlider = _weight_sliders[tag]
		s.set_value_no_signal(_sound.get_mood_weight(tag))
	for i in _meters.size():
		var level: float = _sound.channel_level(i)
		_meters[i].value = level
		_meter_labels[i].text = "%d%%" % roundi(level * 100.0)


func _column(parent: Node, title: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	parent.add_child(col)
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 24)
	col.add_child(l)
	return col


func _slider(parent: Node) -> HSlider:
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.01
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(s)
	return s


func _add_button(parent: Node, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	parent.add_child(b)
