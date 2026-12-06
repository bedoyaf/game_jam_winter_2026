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
## The player's overall size (1 = as drawn, 0.85 = 15 % shorter). Scales the drawing, its shadow
## and the collision heights; the levels scale the hand, tentacle and light-test points by it too.
## Speeds and step lengths stay as they are.  # martin
@export_range(0.5, 1.5, 0.01) var size := 1.0

@export_group("Look")
## Idle breathing: loops through these while standing still (exhale, inhale).
## The first frame is also used while moving if there are no run frames.
@export var breathe_frames: Array[Texture2D] = []
## Run cycle (two steps) while moving. Driven by distance, in sync with the footsteps:
## the first frame and the one halfway through are the ones where a foot lands.
@export var run_frames: Array[Texture2D] = []
## Crouched breathing while still (uses breathe_times). Empty = the breathe frames, squashed.
@export var crouch_breathe_frames: Array[Texture2D] = []
## Crouch walk cycle, driven by distance like run_frames (two crouched steps per loop, so use an
## even count: the first frame and the one halfway through are the footsteps).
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
## How far (world units) the traced shadow shape is grown (+) or shrunk (-) from the sprite's edge.
## Keep it 0: the lighting lights everything inside an occluder without a shadow test, so a grown
## shape shows a bright halo around the player and a shrunk one a dark rim inside him (tested with
## rendered frames). Read once at start.
@export var shadow_grow := 0.0
## Pixel of the frames where the feet touch the ground (all frames share it).
@export var feet_pixel := Vector2(777.0, 2034.0)
## Where the landing foot is on run frames 1 and 5, ahead of the origin (world units):
## each footstep on snow kicks a puff from there.
@export var snow_puff_ahead := 250.0
## Crouched puffs keep this fraction of the SnowKick clumps and of their speed (sneaking kicks less snow).
@export_range(0.0, 1.0) var crouch_puff := 0.3

@export_group("Camera")
## The camera leads this far ahead in the direction you last walked, as a fraction of the visible
## screen width (so it works at any zoom). 0 = centred on the player.
@export_range(0.0, 0.5) var look_ahead := 0.12
## How fast the camera swings over when you turn around (higher = snappier).
@export var look_ahead_speed := 1.2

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
## Frames are shrunk this much before their shadow outline is traced (faster; shadows don't need detail).
const TRACE_DOWNSCALE := 4
## How far (shrunk pixels) the traced outline may stray from the art; higher = fewer points.
const TRACE_EPSILON := 2.0

## Shadow outline per frame, traced from its alpha: texture -> [facing right, facing left].
## Static so a scene reload doesn't trace again (assumes one feet_pixel/sprite_scale for all players).
static var _outlines := {}

var is_crouching := false
## 1 = facing right, -1 = facing left (the frames face right; mirrored for left).
var facing := 1
## Which footstep set plays: a key of FOOTSTEP_VARIANTS (content/sfx/footsteps/<surface>_NN).
var footstep_surface := "snow"
## False = no shadow (the level turns it off while the player hides in cover).
var casts_shadow := true:
	set(v):
		casts_shadow = v
		_occluder.visible = v

var _step_phase := 0.0  # steps walked since starting to move: footsteps on whole numbers, run frames in between

var _idle_time := 0.0
var _frame := 0
var _frame_time := 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _sprite: Sprite2D = $Sprite2D
@onready var _occluder: LightOccluder2D = $LightOccluder2D
@onready var _camera := get_node_or_null("Camera2D") as Camera2D
## A puff of snow on every footstep on snow. Tweak the look on the SnowKick node;
## it is copied into a small pool so puffs can overlap.
@onready var _snow_kick: CPUParticles2D = $SnowKick
var _snow_puffs: Array[CPUParticles2D] = []
var _next_puff := 0
var _puff_amount := 0  # SnowKick settings for a standing step; crouched steps scale them by crouch_puff
var _puff_speed := Vector2.ZERO


func _ready() -> void:
	stand_height *= size  # martin: `size` scales the body; before tracing, so the shadow follows
	crouch_height *= size
	sprite_scale *= size
	_shape.shape = _shape.shape.duplicate()  # own copy, so resizing doesn't affect other instances
	_trace_frames()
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
	_look_ahead(delta)


## Slides the camera (its position, not its offset: level_dog shakes the offset) toward the side
## you face, so you see more of what's ahead.
func _look_ahead(delta: float) -> void:
	if _camera == null:
		return
	var target := facing * look_ahead * get_viewport_rect().size.x / _camera.zoom.x
	_camera.position.x = lerpf(_camera.position.x, target, 1.0 - exp(-look_ahead_speed * delta))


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
	var outline: Array = _outlines.get(tex, [])
	if not outline.is_empty():
		_occluder.occluder = outline[0 if facing > 0 else 1]
	var feet_x := tex.get_width() - feet_pixel.x if facing < 0 else feet_pixel.x
	_sprite.offset = Vector2(-feet_x, -feet_pixel.y)


func _set_height(h: float) -> void:
	_shape.shape.size.y = h
	_shape.position.y = -h * 0.5
	# Without crouch art, squash the sprite (feet stay planted); the crouch frames are drawn crouched.
	var squash := 1.0 if not crouch_frames.is_empty() else h / stand_height
	_sprite.scale = Vector2(sprite_scale, sprite_scale * squash)
	_occluder.scale.y = squash  # the outline is traced from the frame, so squash it with the sprite


## Traces the shadow outline of every frame once (cached across players and reloads).
func _trace_frames() -> void:
	var frames: Array = []
	for list: Array in [breathe_frames, run_frames, crouch_breathe_frames, crouch_frames, [look_back_texture]]:
		frames.append_array(list)
	for tex: Texture2D in frames:
		if tex and not _outlines.has(tex):
			_outlines[tex] = _trace(tex)


## The largest opaque area of a frame as [facing right, facing left] occluders, in player space
## (feet at the origin). Empty if the image can't be read; the occluder in player.tscn stays then.
func _trace(tex: Texture2D) -> Array:
	var src := tex.get_image()
	if src == null:
		return []
	var img := Image.new()
	img.copy_from(src)  # our own copy: resizing must not touch the texture's cached image
	if img.is_compressed():
		img.decompress()
	img.resize(maxi(1, img.get_width() / TRACE_DOWNSCALE), maxi(1, img.get_height() / TRACE_DOWNSCALE))
	var bits := BitMap.new()
	bits.create_from_image_alpha(img, 0.5)
	var best := PackedVector2Array()
	for poly: PackedVector2Array in bits.opaque_to_polygons(Rect2i(Vector2i.ZERO, img.get_size()), TRACE_EPSILON):
		if _area(poly) > _area(best):
			best = poly
	if best.size() < 3:
		return []
	var px := Vector2(tex.get_size()) / Vector2(img.get_size())
	var right := PackedVector2Array()
	for q in best:
		right.append((q * px - feet_pixel) * sprite_scale)
	if shadow_grow != 0.0:
		var grown := PackedVector2Array()
		for poly: PackedVector2Array in Geometry2D.offset_polygon(right, shadow_grow, Geometry2D.JOIN_ROUND):
			if _area(poly) > _area(grown):
				grown = poly
		if grown.size() >= 3:
			right = grown
	# Wind it like this box: with CULL_CLOCKWISE only the far edges cast, so the player stays lit.
	var box := PackedVector2Array([Vector2(-1, 0), Vector2(-1, -1), Vector2(1, -1), Vector2(1, 0)])
	if Geometry2D.is_polygon_clockwise(right) != Geometry2D.is_polygon_clockwise(box):
		right.reverse()
	# Mirrored copy for facing left, reversed so the winding (and so the culling) stays the same.
	var left := PackedVector2Array()
	for i in range(right.size() - 1, -1, -1):
		left.append(Vector2(-right[i].x, right[i].y))
	return [_occluder_polygon(right), _occluder_polygon(left)]


static func _occluder_polygon(points: PackedVector2Array) -> OccluderPolygon2D:
	var occ := OccluderPolygon2D.new()
	occ.polygon = points
	occ.cull_mode = OccluderPolygon2D.CULL_CLOCKWISE
	return occ


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		a += p[i].cross(p[(i + 1) % p.size()])
	return absf(a) * 0.5


func _can_stand() -> bool:
	return not test_move(global_transform, Vector2(0.0, -(stand_height - crouch_height)))
