extends Node
## The shoggoth's looping sound "channels", mixed by mood. Every channel loops
## all the time, in sync; only its volume changes. `default_mood` sets the
## volumes on its own; each entry in `moods` pulls the mix toward its own
## volumes by its weight (0-1), like the eye colour blends for emotions.
##
## Several moods at once: their mixes are averaged by weight (two at full
## strength = halfway between them), and the result replaces the default by
## the total weight (capped at 1). A half-faded mood is half-way to its mix.
##
##   soundscape.fade_mood("suspicious", 1.0, 1.5)   # fade in over 1.5 s
##   soundscape.fade_mood("suspicious", 0.0, 2.0)   # and out again
##   soundscape.set_mood_weight("anger", 0.5)       # instantly

## The loops, one channel each, named after the file (drone.wav -> "drone").
@export var channels: Array[AudioStream] = []
## Level trim per channel in dB, so equal intensities sound about equally loud
## (the recordings differ a lot). Applied on top of the mood volumes.
@export var channel_gain_db: Dictionary[String, float] = {}
## The mix when no mood plays (the shoggoth awake, neutral).
@export var default_mood: ShoggothSoundMood
## Moods that can be faded in on top, by tag.
@export var moods: Array[ShoggothSoundMood] = []
## Overall volume, 0-1.
@export_range(0.0, 1.0, 0.01) var master := 1.0
## Seconds for a channel to follow a volume change (smooths jumps, avoids clicks).
@export_range(0.0, 2.0, 0.05, "suffix:s") var smoothing := 0.25
@export var bus := &"SFX"

var _players: Array[AudioStreamPlayer] = []
var _names := PackedStringArray()
var _levels: Array[float] = []  # current smoothed intensity per channel
var _weights := {}  # tag -> 0..1
var _tweens := {}  # tag -> Tween


func _ready() -> void:
	for stream in channels:
		var p := AudioStreamPlayer.new()
		p.stream = _looping(stream)
		p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
		_names.append(stream.resource_path.get_file().get_basename() if stream else "")
		_levels.append(0.0)
	restart()


func _process(delta: float) -> void:
	var mix := current_mix()
	var step := delta / smoothing if smoothing > 0.0 else 1.0
	for i in _players.size():
		_levels[i] = move_toward(_levels[i], mix.get(_names[i], 0.0) * master, step)
		var trim: float = channel_gain_db.get(_names[i], 0.0)
		_players[i].volume_db = linear_to_db(_levels[i]) + trim if _levels[i] > 0.0001 else -80.0


## Starts every channel from the beginning at the same moment.
func restart() -> void:
	for p in _players:
		if p.stream:
			p.play()


func set_mood_weight(tag: String, weight: float) -> void:
	if _tweens.has(tag):
		(_tweens[tag] as Tween).kill()
		_tweens.erase(tag)
	_weights[tag] = clampf(weight, 0.0, 1.0)


func get_mood_weight(tag: String) -> float:
	return _weights.get(tag, 0.0)


## Fades a mood's weight to `weight` over `time` seconds.
func fade_mood(tag: String, weight: float, time: float) -> void:
	set_mood_weight(tag, get_mood_weight(tag))
	var tw := create_tween()
	tw.tween_method(func(w: float) -> void: _weights[tag] = w, get_mood_weight(tag), clampf(weight, 0.0, 1.0), maxf(time, 0.01))
	_tweens[tag] = tw


## Channel name -> intensity 0-1 for the current mood weights (before master and trims).
func current_mix() -> Dictionary:
	var base: Dictionary = default_mood.volumes if default_mood else {}
	var total := 0.0
	for m in moods:
		total += get_mood_weight(m.tag)
	var mix := {}
	for ch in _names:
		var v: float = base.get(ch, 0.0)
		if total > 0.0:
			var avg := 0.0
			for m in moods:
				avg += get_mood_weight(m.tag) * (m.volumes.get(ch, v) as float)
			v = lerpf(v, avg / total, minf(total, 1.0))
		mix[ch] = v
	return mix


func channel_names() -> PackedStringArray:
	return _names


## Current (smoothed) intensity of channel `i`, with master, for meters.
func channel_level(i: int) -> float:
	return _levels[i]


## A copy of `stream` set to loop (the imported file is left alone).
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
