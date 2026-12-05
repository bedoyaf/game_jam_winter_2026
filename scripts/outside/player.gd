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
## The first frame is also used while moving if there are no run frames.
@export var breathe_frames: Array[Texture2D] = []
## Run cycle (two steps) while moving. Driven by distance, in sync with the footsteps:
## the first frame and the one halfway through are the ones where a foot lands.
@export var run_frames: Array[Texture2D] = []
## Crouched breathing while still (uses breathe_times). Empty = the breathe frames, squashed.
@export var crouch_breathe_frames: Array[Texture2D] = []
## Crouch walk cycle, driven by distance like run_frames (two crouched steps per loop).
## Empty = the run frames, squashed. With crouch art the sprite isn't squashed.
@export var crouch_frames: Array[Texture2D] = []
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
## Where the landing foot is on run frames 1 and 5, ahead of the origin (world units):
## each footstep on snow kicks a puff from there.
@export var snow_puff_ahead := 250.0
## Crouched puffs keep this fraction of the SnowKick clumps and of their speed (sneaking kicks less snow).
@export_range(0.0, 1.0) var crouch_puff := 0.3

@export_group("Sound")
## World units walked between footsteps (standing / crouched).
@export var stride := 1000.0
@export var crouch_stride := 640.0
## Crouched steps are this much quieter (dB).
@export var crouch_step_db := -8.0

const FOOTSTEP_VARIANTS := {"snow": 6, "wood": 5}
## Volume (dB) per surface: the wooden floor is louder in the files than snow.
const FOOTSTEP_DB := {"snow": 0.0, "wood": -7.0}
## Snow puffs in flight at once (one per footstep; each lives ~0.5 s).
const SNOW_PUFFS := 3

var is_crouching := false
## 1 = facing right, -1 = facing left (the frames face right; mirrored for left).
var facing := 1
## Which footstep set plays: a key of FOOTSTEP_VARIANTS (content/sfx/footsteps/<surface>_NN).
var footstep_surface := "snow"

var _step_phase := 0.0  # steps walked since starting to move: footsteps on whole numbers, run frames in between

var _idle_time := 0.0
var _frame := 0
var _frame_time := 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _sprite: Sprite2D = $Sprite2D
@onready var _occluder: LightOccluder2D = $LightOccluder2D
## A puff of snow on every footstep on snow. Tweak the look on the SnowKick node;
## it is copied into a small pool so puffs can overlap.
@onready var _snow_kick: CPUParticles2D = $SnowKick
var _snow_puffs: Array[CPUParticles2D] = []
var _next_puff := 0
var _puff_amount := 0  # SnowKick settings for a standing step; crouched steps scale them by crouch_puff
var _puff_speed := Vector2.ZERO


func _ready() -> void:
	_shape.shape = _shape.shape.duplicate()  # own copy, so resizing doesn't affect other instances
	_set_height(stand_height)
	_puff_amount = _snow_kick.amount
	_puff_speed = Vector2(_snow_kick.initial_velocity_min, _snow_kick.initial_velocity_max)
	_snow_puffs.append(_snow_kick)
	for i in SNOW_PUFFS - 1:
		var puff := _snow_kick.duplicate() as CPUParticles2D
		add_child(puff)
		_snow_puffs.append(puff)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	# Crouch while held; stay down if there's no room to stand.
	var wants_crouch := Input.is_action_pressed("crouch")
	if wants_crouch != is_crouching and (wants_crouch or _can_stand()):
		is_crouching = wants_crouch
		_set_height(crouch_height if is_crouching else stand_height)
		AudioManager.play_sfx("player/cloth_%02d" % randi_range(1, 3), -6.0)

	var dir := Input.get_axis("move_left", "move_right")
	var speed := crouch_speed if is_crouching else walk_speed
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
		velocity.x = move_toward(velocity.x, dir * speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	move_and_slide()
	_footsteps(delta)


## One footstep every `stride` units walked on the floor; the first comes half a stride in.
func _footsteps(delta: float) -> void:
	if not is_on_floor() or absf(velocity.x) < 1.0:
		_step_phase = 0.0
		return
	var step_len := crouch_stride if is_crouching else stride
	if _step_phase == 0.0:
		_step_phase = 0.5
	var before := floorf(_step_phase)
	_step_phase += absf(velocity.x) * delta / step_len
	if floorf(_step_phase) > before:
		var n: int = FOOTSTEP_VARIANTS.get(footstep_surface, 1)
		var db: float = FOOTSTEP_DB.get(footstep_surface, 0.0) + (crouch_step_db if is_crouching else 0.0)
		AudioManager.play_sfx("footsteps/%s_%02d" % [footstep_surface, randi_range(1, n)], db)
		if footstep_surface == "snow":
			_snow_puff()


## Kicks a puff of snow from the landing foot, thrown back against the walking direction.
## Crouched steps kick a smaller, slower puff.
func _snow_puff() -> void:
	var puff := _snow_puffs[_next_puff]
	_next_puff = (_next_puff + 1) % _snow_puffs.size()
	var dir := signf(velocity.x) if velocity.x != 0.0 else float(facing)
	puff.position = Vector2(dir * snow_puff_ahead, puff.position.y)
	puff.direction = Vector2(-dir, -1.4)
	var k := crouch_puff if is_crouching else 1.0
	puff.amount = maxi(1, roundi(_puff_amount * k))
	puff.initial_velocity_min = _puff_speed.x * k
	puff.initial_velocity_max = _puff_speed.y * k
	puff.restart()


func _process(delta: float) -> void:
	_animate(delta)


## Breathing while still (standing or crouched); after standing a while, a look back over the shoulder.
## Moving plays the run or crouch-walk cycle.
func _animate(delta: float) -> void:
	if breathe_frames.is_empty():
		return
	var crouch_art := is_crouching and not crouch_frames.is_empty()
	var cycle := crouch_frames if crouch_art else run_frames
	var idle := crouch_breathe_frames if is_crouching and not crouch_breathe_frames.is_empty() else breathe_frames
	var tex: Texture2D = idle[0]
	var moving := absf(velocity.x) > 1.0
	if moving and not cycle.is_empty():
		var n := cycle.size()
		tex = cycle[int(_step_phase * n * 0.5) % n]
	if moving:
		_idle_time = 0.0
		_frame = 0
		_frame_time = 0.0
	else:
		_idle_time = 0.0 if is_crouching else _idle_time + delta  # no look back while crouched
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
				_frame = (_frame + 1) % idle.size()
			tex = idle[_frame % idle.size()]
	_sprite.texture = tex
	# Mirror for facing left; keep the feet on the origin either way.
	_sprite.flip_h = facing < 0
	var feet_x := tex.get_width() - feet_pixel.x if facing < 0 else feet_pixel.x
	_sprite.offset = Vector2(-feet_x, -feet_pixel.y)


func _set_height(h: float) -> void:
	var w: float = _shape.shape.size.x
	_shape.shape.size.y = h
	_shape.position.y = -h * 0.5
	# Without crouch art, squash the sprite (feet stay planted); the crouch frames are drawn crouched.
	var squash := 1.0 if not crouch_frames.is_empty() else h / stand_height
	_sprite.scale = Vector2(sprite_scale, sprite_scale * squash)
	var occ := OccluderPolygon2D.new()  # casts the player's shadow
	occ.polygon = PackedVector2Array([
		Vector2(-w * 0.5, 0), Vector2(-w * 0.5, -h), Vector2(w * 0.5, -h), Vector2(w * 0.5, 0)])
	occ.cull_mode = OccluderPolygon2D.CULL_CLOCKWISE  # only far edges cast, so the player stays lit
	_occluder.occluder = occ


func _can_stand() -> bool:
	return not test_move(global_transform, Vector2(0.0, -(stand_height - crouch_height)))
