extends Node
## Shows some ParallaxTrees only while the camera is over the park (act 3's forest). Their layers
## repeat forever, so this keeps the forest's extra bushes and foreground trees out of the town.
## It fades them with each one's `tint_amount`; give each a `tint` of its own colour with alpha 0.  # jakub
## Never shows them indoors: the interiors sit at world x inside the park's range, so it follows
## `outdoors_hint` (the street's foreground bushes, which the level hides indoors).

## ParallaxTrees nodes (scenes/parallax_trees/parallax_trees.tscn) to fade.
@export var trees: Array[Node2D] = []
## Hidden while the player is indoors (the `outdoor_foreground` group); the trees follow it.
@export var outdoors_hint: CanvasItem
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
	# fully faded out or indoors: don't draw them at all (their blur is expensive)  # filip
	var show := k > 0.0 and (outdoors_hint == null or outdoors_hint.visible)
	for t in trees:
		if t.visible != show:
			t.visible = show
	if k == _shown:
		return
	_shown = k
	for t in trees:
		t.set("tint_amount", 1.0 - k)
