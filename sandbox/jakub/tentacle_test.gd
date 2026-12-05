extends Node2D
## Sandbox: test the Tentacle. Move with the arrow keys, hover a lamp in range, click it.

const SPEED := 220.0
const LAMP_ON := Color(1.0, 0.85, 0.4)
const LAMP_OFF := Color(0.15, 0.15, 0.15)

@onready var _player: Node2D = %FakePlayer
@onready var _tentacle: Node2D = %Tentacle
@onready var _lamps: Node2D = %Lamps


func _ready() -> void:
	for lamp: Polygon2D in _lamps.get_children():
		var target := lamp.get_node("TentacleTarget") as TentacleTarget
		target.activated.connect(_toggle.bind(lamp))
	_tentacle.used.connect(func(target: TentacleTarget) -> void: print("tentacle used: ", target.get_parent().name))
	_tentacle.missed.connect(func() -> void: print("tentacle missed"))


func _process(delta: float) -> void:
	_player.position.x += Input.get_axis("ui_left", "ui_right") * SPEED * delta


func _toggle(lamp: Polygon2D) -> void:
	lamp.color = LAMP_OFF if lamp.color == LAMP_ON else LAMP_ON
