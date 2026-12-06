extends Node2D
## Newspaper test: A/D walk the stand-in player, E reads the paper.

@onready var _player: Node2D = %Player


func _process(delta: float) -> void:
	_player.position.x += Input.get_axis("move_left", "move_right") * 900.0 * delta
