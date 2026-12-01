extends Node
## Global settings, saved to user://settings.cfg. Register as autoload named "Settings".
##
## Usage (e.g. from a settings panel):
##   Settings.set_volume("Music", slider.value)   # 0..1, buses: Master, Music, SFX
##   Settings.get_volume("Music")                 # to init the slider
##   Settings.set_fullscreen(checkbox.button_pressed)
##   Settings.fullscreen                          # to init the checkbox

const PATH := "user://settings.cfg"

var volumes := {"Master": 1.0, "Music": 1.0, "SFX": 1.0}
var fullscreen := false


func _ready() -> void:
	_load()
	# Deferred so AudioManager has created its buses first, whatever the autoload order.
	_apply.call_deferred()


func set_volume(bus: String, value: float) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	AudioManager.set_bus_volume(bus, volumes[bus])
	_save()


func get_volume(bus: String) -> float:
	return volumes.get(bus, 1.0)


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_window()
	_save()


func _apply() -> void:
	for bus in volumes:
		AudioManager.set_bus_volume(bus, volumes[bus])
	# Browsers only allow fullscreen after a click, so don't force it on startup there.
	if not OS.has_feature("web"):
		_apply_window()


func _apply_window() -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)


func _save() -> void:
	var cfg := ConfigFile.new()
	for bus in volumes:
		cfg.set_value("audio", bus, volumes[bus])
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return  # first run, keep defaults
	for bus in volumes:
		volumes[bus] = cfg.get_value("audio", bus, 1.0)
	fullscreen = cfg.get_value("video", "fullscreen", false)
