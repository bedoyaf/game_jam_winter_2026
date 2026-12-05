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

@export_group("Look")
## Idle breathing: loops through these while standing still (exhale, inhale).
## The first frame is also used while walking and crouching.
@export var breathe_frames: Array[Texture2D] = []
## Seconds each breathe frame is held (matched by index; cycles if shorter).
@export var breathe_times: PackedFloat32Array = [1.6, 1.1]
## Shown after standing still for `look_back_after` seconds, for `look_back_time` seconds.
@export var look_back_texture: Texture2D
@export var look_back_after := 6.0
@export var look_back_time := 2.5
## The art is drawn bigger than the world: stand_height / figure height in sprite pixels.
@export var sprite_scale := 0.5534
## Pixel of the frames where the feet touch the ground (all frames share it).
@export var feet_pixel := Vector2(777.0, 2034.0)

var is_crouching := false
## 1 = facing right, -1 = facing left (the frames face right; mirrored for left).
var facing := 1

var _idle_time := 0.0
var _frame := 0
var _frame_time := 0.0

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
		facing = 1 if dir > 0.0 else -1
		velocity.x = move_toward(velocity.x, dir * speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	move_and_slide()


func _process(delta: float) -> void:
	_animate(delta)


## Breathing while standing still; after a while a look back over the shoulder.
func _animate(delta: float) -> void:
	if breathe_frames.is_empty():
		return
	var tex: Texture2D = breathe_frames[0]
	if absf(velocity.x) > 1.0 or is_crouching:
		_idle_time = 0.0
		_frame = 0
		_frame_time = 0.0
	else:
		_idle_time += delta
		if look_back_texture and _idle_time >= look_back_after:
			tex = look_back_texture
			if _idle_time >= look_back_after + look_back_time:
				_idle_time = 0.0
				_frame = 0
				_frame_time = 0.0
		else:
			_frame_time += delta
			var hold := breathe_times[_frame % breathe_times.size()] if not breathe_times.is_empty() else 1.5
			if _frame_time >= hold:
				_frame_time = 0.0
				_frame = (_frame + 1) % breathe_frames.size()
			tex = breathe_frames[_frame]
	_sprite.texture = tex
	# Mirror for facing left; keep the feet on the origin either way.
	_sprite.flip_h = facing < 0
	var feet_x := tex.get_width() - feet_pixel.x if facing < 0 else feet_pixel.x
	_sprite.offset = Vector2(-feet_x, -feet_pixel.y)


func _set_height(h: float) -> void:
	var w: float = _shape.shape.size.x
	_shape.shape.size.y = h
	_shape.position.y = -h * 0.5
	# placeholder crouch: squash the sprite (feet stay planted)
	_sprite.scale = Vector2(sprite_scale, sprite_scale * h / stand_height)
	var occ := OccluderPolygon2D.new()  # casts the player's shadow
	occ.polygon = PackedVector2Array([
		Vector2(-w * 0.5, 0), Vector2(-w * 0.5, -h), Vector2(w * 0.5, -h), Vector2(w * 0.5, 0)])
	occ.cull_mode = OccluderPolygon2D.CULL_CLOCKWISE  # only far edges cast, so the player stays lit
	_occluder.occluder = occ


func _can_stand() -> bool:
	return not test_move(global_transform, Vector2(0.0, -(stand_height - crouch_height)))
