extends CharacterBody2D
## Outside player prototype: walk left/right, crouch. Origin is at the feet.
## World scale: 1 unit = 1 sprite pixel (the character sprite is ~1000 px tall).

@export var walk_speed := 1760.0
@export var crouch_speed := 800.0
@export var acceleration := 11200.0
@export var friction := 14400.0
@export var gravity := 15680.0
@export var stand_height := 990.0
@export var crouch_height := 660.0

var is_crouching := false

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _sprite: Sprite2D = $Sprite2D
@onready var _occluder: LightOccluder2D = $LightOccluder2D


func _ready() -> void:
	_shape.shape = _shape.shape.duplicate()  # own copy, so resizing doesn't affect other instances
	_set_height(stand_height)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	# Crouch while held; stay down if there's no room to stand.
	var wants_crouch := Input.is_action_pressed("crouch")
	if wants_crouch != is_crouching and (wants_crouch or _can_stand()):
		is_crouching = wants_crouch
		_set_height(crouch_height if is_crouching else stand_height)

	var dir := Input.get_axis("move_left", "move_right")
	var speed := crouch_speed if is_crouching else walk_speed
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	move_and_slide()


func _set_height(h: float) -> void:
	var w: float = _shape.shape.size.x
	_shape.shape.size.y = h
	_shape.position.y = -h * 0.5
	_sprite.scale.y = h / stand_height  # placeholder crouch: squash the sprite (feet stay planted)
	var occ := OccluderPolygon2D.new()  # casts the player's shadow
	occ.polygon = PackedVector2Array([
		Vector2(-w * 0.5, 0), Vector2(-w * 0.5, -h), Vector2(w * 0.5, -h), Vector2(w * 0.5, 0)])
	occ.cull_mode = OccluderPolygon2D.CULL_CLOCKWISE  # only far edges cast, so the player stays lit
	_occluder.occluder = occ


func _can_stand() -> bool:
	return not test_move(global_transform, Vector2(0.0, -(stand_height - crouch_height)))
