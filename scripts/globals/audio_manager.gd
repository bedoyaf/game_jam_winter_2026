extends Node
## Global audio manager. Register as autoload named "AudioManager".
##
## Usage:
##   AudioManager.play_sfx("jump")                  # res://content/sfx/jump.(ogg|wav|mp3)
##   AudioManager.play_sfx("ui/click", -6.0)        # subfolders work, volume in dB
##   AudioManager.play_sfx(preload("res://x.wav"))  # or pass an AudioStream directly
##   AudioManager.play_sfx_at("hit", global_position)  # positional 2D sound
##   AudioManager.play_music("menu_theme")          # res://content/music/menu_theme.*, crossfades
##   AudioManager.play_music("menu_theme", 1.0, -6.0)  # ...quieter (volume in dB)
##   AudioManager.stop_music()
##   AudioManager.set_bus_volume("Music", 0.5)      # linear 0..1, for the settings menu

const SFX_DIR := "res://content/sfx/"
const MUSIC_DIR := "res://content/music/"
const EXTENSIONS := ["ogg", "wav", "mp3"]
const SFX_POOL_SIZE := 16

var _sfx_pool: Array[AudioStreamPlayer] = []
var _next_sfx := 0
var _music_players: Array[AudioStreamPlayer] = []
var _active_music := 0
var _music_tween: Tween
var _cache := {}


func _ready() -> void:
	# Keep playing (and fading) while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")

	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.append(p)

	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		add_child(m)
		_music_players.append(m)


# --- SFX ---------------------------------------------------------------------

## Plays a non-positional sound effect. `sound` is a name (relative to SFX_DIR,
## no extension) or an AudioStream.
func play_sfx(sound: Variant, volume_db := 0.0, pitch_variance := 0.1) -> AudioStreamPlayer:
	var stream := _resolve(sound, SFX_DIR)
	if stream == null:
		return null
	var p := _get_sfx_player()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
	p.play()
	return p


## Plays a sound at a 2D world position. The player frees itself when done.
func play_sfx_at(sound: Variant, position: Vector2, volume_db := 0.0, pitch_variance := 0.1) -> AudioStreamPlayer2D:
	var stream := _resolve(sound, SFX_DIR)
	if stream == null:
		return null
	var p := AudioStreamPlayer2D.new()
	p.stream = stream
	p.bus = "SFX"
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
	p.finished.connect(p.queue_free)
	get_tree().current_scene.add_child(p)
	p.global_position = position
	p.play()
	return p


## Plays a sound at a 3D world position. The player frees itself when done.
func play_sfx_at_3d(sound: Variant, position: Vector3, volume_db := 0.0, pitch_variance := 0.1) -> AudioStreamPlayer3D:
	var stream := _resolve(sound, SFX_DIR)
	if stream == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = "SFX"
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
	p.finished.connect(p.queue_free)
	get_tree().current_scene.add_child(p)
	p.global_position = position
	p.play()
	return p


# --- Music -------------------------------------------------------------------

## Crossfades to a new track. Does nothing if that track is already playing.
## `volume_db` plays this track quieter (negative) or louder, on top of the Music bus.
## Remember to enable "Loop" in the import settings of music files.
func play_music(sound: Variant, fade_time := 1.0, volume_db := 0.0) -> void:
	var stream := _resolve(sound, MUSIC_DIR)
	if stream == null:
		return
	var current := _music_players[_active_music]
	if current.playing and current.stream == stream:
		return

	_active_music = 1 - _active_music
	var next := _music_players[_active_music]
	next.stream = stream
	next.volume_linear = 0.0
	var target := db_to_linear(volume_db)
	next.play()

	_kill_music_tween()
	_music_tween = create_tween().set_parallel()
	_music_tween.tween_property(next, "volume_linear", target, fade_time)
	if current.playing:
		_music_tween.tween_property(current, "volume_linear", 0.0, fade_time)
	_music_tween.chain().tween_callback(current.stop)


func stop_music(fade_time := 1.0) -> void:
	var current := _music_players[_active_music]
	if not current.playing:
		return
	_kill_music_tween()
	_music_tween = create_tween()
	_music_tween.tween_property(current, "volume_linear", 0.0, fade_time)
	_music_tween.tween_callback(current.stop)


func is_music_playing() -> bool:
	return _music_players[_active_music].playing


# --- Volume (for the settings menu) -----------------------------------------

## `linear` is 0..1. Bus names: "Master", "Music", "SFX".
func set_bus_volume(bus: StringName, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		push_warning("AudioManager: bus '%s' does not exist" % bus)
		return
	linear = clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(linear))
	AudioServer.set_bus_mute(idx, linear <= 0.0)


func get_bus_volume(bus: StringName) -> float:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return 0.0
	if AudioServer.is_bus_mute(idx):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(idx))


# --- Internals ---------------------------------------------------------------

func _get_sfx_player() -> AudioStreamPlayer:
	# Prefer an idle player; if all are busy, reuse the next one in rotation.
	for i in SFX_POOL_SIZE:
		var idx := (_next_sfx + i) % SFX_POOL_SIZE
		if not _sfx_pool[idx].playing:
			_next_sfx = (idx + 1) % SFX_POOL_SIZE
			return _sfx_pool[idx]
	var p := _sfx_pool[_next_sfx]
	_next_sfx = (_next_sfx + 1) % SFX_POOL_SIZE
	return p


func _resolve(sound: Variant, dir: String) -> AudioStream:
	if sound is AudioStream:
		return sound
	if sound is String or sound is StringName:
		var key := dir + String(sound)
		if _cache.has(key):
			return _cache[key]
		for ext in EXTENSIONS:
			var path := "%s.%s" % [key, ext]
			if ResourceLoader.exists(path):
				var stream: AudioStream = load(path)
				_cache[key] = stream
				return stream
		push_warning("AudioManager: sound '%s' not found in %s" % [sound, dir])
		return null
	push_warning("AudioManager: expected a name or AudioStream, got %s" % type_string(typeof(sound)))
	return null


func _ensure_bus(bus_name: StringName) -> void:
	# Creates the bus at runtime if it isn't in the bus layout yet,
	# so the template works without any editor setup.
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _kill_music_tween() -> void:
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
