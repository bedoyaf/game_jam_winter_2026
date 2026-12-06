extends Node
## Shows some ParallaxTrees only while the camera is over the park (act 3's forest). Their layers
## repeat forever, so this keeps the forest's extra bushes and foreground trees out of the town.
## It fades them with each one's `tint_amount`; give each a `tint` of its own colour with alpha 0.  # jakub

## ParallaxTrees nodes (scenes/parallax_trees/parallax_trees.tscn) to fade.
@export var trees: Array[Node2D] = []
@export var from_x := 36400.0  ## world x where the park starts
@export var to_x := 82000.0  ## world x where it ends
@export var fade := 5000.0  ## world units of camera travel over which they fade in or out

var _shown := -1.0


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var x := cam.get_screen_center_position().x
	var k := clampf((x - from_x + fade) / fade, 0.0, 1.0) * clampf((to_x + fade - x) / fade, 0.0, 1.0)
	if k == _shown:
		return
	_shown = k
	for t in trees:
		t.set("tint_amount", 1.0 - k)
		t.visible = k > 0.0  # fully faded out: don't draw it at all (its blur is expensive)  # filip
