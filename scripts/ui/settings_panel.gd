extends Control


func _ready() -> void:
	for bus in ["Master", "Music", "SFX"]:
		var slider: HSlider = get_node("%" + bus)
		slider.value = Settings.get_volume(bus)
		slider.value_changed.connect(func(v): Settings.set_volume(bus, v))
	%Fullscreen.button_pressed = Settings.fullscreen
	%Fullscreen.toggled.connect(Settings.set_fullscreen)
	%Back.pressed.connect(hide)
