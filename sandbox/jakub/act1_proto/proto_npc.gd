extends Node2D
## Act 1 prototype NPC: a grey box that runs a list of simple steps.
##
## Steps (dictionaries, run in order):
##   {"walk": x}  {"wait": seconds}  {"say": "text"}  {"face": -1/1/0}
##   {"hide": true}  {"show": x}  {"call": some_callable}
## run(steps, true) loops the list.

signal said(who: String, text: String)

var npc_name := "NPC"
## -1 looks left, 1 looks right, 0 looks both ways.
var facing := -1
var body_height := 70.0
## How far (px) the NPC can see a lit player. 0 = never catches you.
var view_range := 300.0
## Candle carried by the NPC. 0 = no candle.
var candle_radius := 0.0
## The NPC only sees / lights inside this x range (its room).
var clip := Vector2(-100000.0, 100000.0)
var speed := 70.0
## Hidden NPCs don't draw, see or light anything.
var active := true

var _steps: Array = []
var _queue: Array = []
var _loop := false
var _wait := 0.0


func run(steps: Array, loop := false) -> void:
	_steps = steps
	_queue = steps.duplicate()
	_loop = loop
	_wait = 0.0


func is_idle() -> bool:
	return _queue.is_empty() and not _loop and _wait <= 0.0


func candle_position() -> Vector2:
	return global_position + Vector2(facing * 12.0, -body_height + 10.0)


func _process(delta: float) -> void:
	queue_redraw()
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
		var dx := target - position.x
		if absf(dx) <= speed * delta:
			position.x = target
			_queue.pop_front()
		else:
			facing = 1 if dx > 0.0 else -1
			position.x += signf(dx) * speed * delta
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
		position.x = float(step["show"])
		active = true
	elif step.has("call"):
		(step["call"] as Callable).call()


func _draw() -> void:
	if not active:
		return
	var body := Color(0.05, 0.05, 0.05)
	draw_rect(Rect2(-11.0, -body_height, 22.0, body_height), body)
	draw_circle(Vector2(0.0, -body_height - 9.0), 10.0, body)
	if facing != 0:
		draw_circle(Vector2(facing * 5.0, -body_height - 11.0), 2.5, Color(1, 1, 1, 0.9))
	if candle_radius > 0.0:
		draw_circle(candle_position() - global_position, 4.0, Color(1.0, 0.9, 0.5))
	draw_string(ThemeDB.fallback_font, Vector2(-30.0, -body_height - 26.0), npc_name,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.75))
