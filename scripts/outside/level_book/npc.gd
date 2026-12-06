@tool
extends Node2D
## Act 1 NPC: draws a sprite (or a grey box) and runs a list of simple steps.
## Origin is at the feet. Steps (dictionaries, run in order):
##   {"walk": global x}  {"wait": seconds}  {"say": "text"}  {"face": -1/1/0}
##   {"hide": true}  {"show": global x}  {"call": some_callable}
## run(steps, true) loops the list. Hidden NPCs (active = false) don't draw, see or light.
## Without a level script: pick a `behaviour` in the inspector. PATROL walks between the NPC's
## Marker2D children (add them, drag them; the editor draws the route). Every NPC is in group "npc".

signal said(who: String, text: String)

enum Behaviour { STAND, PATROL }

@export var npc_name := "NPC"
## -1 looks left, 1 looks right, 0 looks both ways.
@export_range(-1, 1) var facing := -1:
	set(v): facing = v; _update_candle(); queue_redraw()
@export var body_height := 990.0:  ## world units; the sprite is scaled to this
	set(v): body_height = v; _update_candle(); queue_redraw()
## How far the NPC sees a lit player. 0 = never catches you.
@export var view_range := 5000.0
## Catches you this close (world units), lit or not, facing you or not, unless you're in cover
## (the patrol bumping into you). 0 = only by sight, in the light.
@export var touch_range := 0.0
## Seconds a lit player must stay in view before this NPC notices them (higher = more lenient).
## Used by levels that call notices() (act 2).
@export var notice_time := 0.1
## The NPC only sees (and its candle only counts) inside this x range: its room.
@export var room := Vector2(-1e7, 1e7)
@export var speed := 1200.0  ## world units / s
@export var active := true:
	set(v): active = v; visible = v

@export_group("Behaviour")
## What the NPC does on its own until a level script gives it steps with run().
## STAND: stays put. PATROL: walks to each Marker2D child in order, then loops.
@export var behaviour := Behaviour.STAND:
	set(v): behaviour = v; queue_redraw()
## Seconds the patrol waits at each point.
@export var patrol_wait := 1.5

@export_group("Look")
## Character sprite; empty = grey box placeholder.
@export var texture: Texture2D:
	set(v): texture = v; queue_redraw()
## Part of the texture that is the figure (feet at its bottom center).
@export var figure_rect := Rect2(161, 96, 271, 1014):
	set(v): figure_rect = v; queue_redraw()
## World units above the feet that are not drawn (e.g. hidden behind a windowsill):
## the NPC keeps its full size and only the part above this shows.
@export var hidden_below := 0.0:
	set(v): hidden_below = v; queue_redraw()

@export_group("Candle")
## Range of the light at the NPC's head (candle, lantern): what they see by. 0 = no light.
@export var candle_radius := 0.0:
	set(v): candle_radius = v; _update_candle(); queue_redraw()
## Where the light sits, from the feet, in world units, for the NPC facing right
## (mirrored when it faces left). The editor shows it as a yellow cross.
@export var light_position := Vector2(0.0, -891.0):
	set(v): light_position = v; _update_candle(); queue_redraw()

var _steps: Array = []
var _queue: Array = []
var _loop := false
var _wait := 0.0
var _candle: LightSource
var _patrol_xs: Array[float] = []  # global x of the patrol points, taken at start (they move with the NPC)
var _seen_since := -1.0  # when the player came into view (s), -1 = not in view
var _seen_last := -1.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_update_candle()
	if Engine.is_editor_hint():
		return
	add_to_group("npc")
	for m in _patrol_markers():
		_patrol_xs.append(m.global_position.x)
	start_behaviour()


## (Re)starts the inspector `behaviour`, e.g. after a scripted run() is over.
func start_behaviour() -> void:
	if behaviour == Behaviour.PATROL and not _patrol_xs.is_empty():
		var steps := []
		for x in _patrol_xs:
			steps.append_array([{"walk": x}, {"wait": patrol_wait}])
		run(steps, true)


## Call every frame with whether the NPC can see the lit player; true once that has lasted
## `notice_time` seconds in a row (a gap of more than 0.2 s starts the count over).
func notices(sees: bool) -> bool:
	if not sees:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if _seen_since < 0.0 or now - _seen_last > 0.2:
		_seen_since = now
	_seen_last = now
	return now - _seen_since >= notice_time


func _patrol_markers() -> Array[Marker2D]:
	var out: Array[Marker2D] = []
	for c in get_children():
		if c is Marker2D:
			out.append(c)
	return out


func run(steps: Array, loop := false) -> void:
	_steps = steps
	_queue = steps.duplicate()
	_loop = loop
	_wait = 0.0


func is_idle() -> bool:
	return _queue.is_empty() and not _loop and _wait <= 0.0


func _update_candle() -> void:
	if not is_inside_tree():
		return
	if candle_radius <= 0.0:
		if _candle:
			_candle.queue_free()
			_candle = null
		return
	if _candle == null:
		_candle = LightSource.new()
		_candle.color = Color(1.0, 0.75, 0.45)
		_candle.energy = 1.2
		_candle.fog = 0.04
		_candle.glow = 0.5
		_candle.halo = 0.1
		_candle.flicker = 0.15
		add_child(_candle)  # not owned, so never saved into the scene
	_candle.light_range = candle_radius
	_candle.falloff_radius = candle_radius * 0.35
	_candle.glow_size = 50.0
	_candle.halo_size = candle_radius * 0.15
	_candle.position = Vector2(light_position.x * (-1.0 if facing < 0 else 1.0), light_position.y)
	_candle.set_meta("room", room)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if behaviour == Behaviour.PATROL:
			queue_redraw()  # follow the markers while they're dragged
		return
	if _candle:
		_candle.set_meta("room", room)
	if _wait > 0.0:
		_wait -= delta
		return
	if _queue.is_empty():
		if _loop and not _steps.is_empty():
			_queue = _steps.duplicate()
		return
	var step: Dictionary = _queue[0]
	if step.has("walk"):
		var target := float(step["walk"])
		var dx := target - global_position.x
		if absf(dx) <= speed * delta:
			global_position.x = target
			_queue.pop_front()
		else:
			facing = 1 if dx > 0.0 else -1
			global_position.x += signf(dx) * speed * delta
		return
	_queue.pop_front()
	if step.has("wait"):
		_wait = float(step["wait"])
	elif step.has("say"):
		said.emit(npc_name, str(step["say"]))
	elif step.has("face"):
		facing = int(step["face"])
	elif step.has("hide"):
		active = false
	elif step.has("show"):
		global_position.x = float(step["show"])
		active = true
	elif step.has("call"):
		(step["call"] as Callable).call()


func _draw() -> void:
	if texture:
		var s := body_height / figure_rect.size.y
		# Mirror when looking left (the sprite leans right by default).
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-s if facing < 0 else s, s))
		var shown := figure_rect.size.y - clampf(hidden_below / s, 0.0, figure_rect.size.y)
		var src := Rect2(figure_rect.position, Vector2(figure_rect.size.x, shown))
		var dst := Rect2(-figure_rect.size.x * 0.5, -figure_rect.size.y, figure_rect.size.x, shown)
		draw_texture_rect_region(texture, dst, src)
		draw_set_transform(Vector2.ZERO)
	else:
		var w := body_height * 0.3
		var head := body_height * 0.14
		var c := Color(0.08, 0.08, 0.08)
		draw_rect(Rect2(-w * 0.5, -body_height + head * 2.0, w, body_height - head * 2.0), c)
		draw_circle(Vector2(0.0, -body_height + head), head, c)
		if facing != 0:
			draw_circle(Vector2(facing * head * 0.5, -body_height + head * 0.8), head * 0.25, Color(0.9, 0.9, 0.9))
	if Engine.is_editor_hint() and candle_radius > 0.0:
		# Editor-only marker for light_position.
		var p := Vector2(light_position.x * (-1.0 if facing < 0 else 1.0), light_position.y)
		var r := body_height * 0.06
		draw_line(p - Vector2(r, 0.0), p + Vector2(r, 0.0), Color(1.0, 0.85, 0.2), r * 0.15)
		draw_line(p - Vector2(0.0, r), p + Vector2(0.0, r), Color(1.0, 0.85, 0.2), r * 0.15)
	if Engine.is_editor_hint() and behaviour == Behaviour.PATROL:
		# Editor-only patrol route through the Marker2D children.
		var markers := _patrol_markers()
		var w := body_height * 0.02
		for i in markers.size():
			var a := markers[i].position
			draw_circle(a, w * 3.0, Color(0.3, 0.8, 1.0))
			if markers.size() > 1:
				draw_line(a, markers[(i + 1) % markers.size()].position, Color(0.3, 0.8, 1.0, 0.6), w)
