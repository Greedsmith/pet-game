class_name PlaceholderCreature
extends Node2D
## A stand-in creature for M0–M3 (technical design §10.2: systems never wait
## for art). Drawn from rectangles in art pixels; walks the ground band or, as
## a flyer, drifts through the sky band. The node's position is its feet.

signal clicked(creature: PlaceholderCreature)

const ANIM_FPS: float = 6.0
const HOP_SECONDS: float = 0.45
const HEART_SECONDS: float = 1.2

@export var display_name: String = "Ember"
@export var body_color: Color = Color("d8643c")
@export var belly_color: Color = Color("f2c27b")
@export var body_size: Vector2i = Vector2i(18, 12)
@export var speed: float = 9.0
@export var flyer: bool = false

var min_x: float = 0.0
var max_x: float = 100.0
var ground_y: float = 0.0
var sky_y: float = 0.0
var hovered: bool = false:
	set(value):
		if value != hovered:
			hovered = value
			queue_redraw()

var _x: float = 0.0
var _dir: float = 1.0
var _anim_time: float = 0.0
var _frame: int = 0
var _hop_left: float = 0.0
var _heart_left: float = 0.0
var _pause_left: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(start_x: float, ground: float, sky: float, left: float, right: float, seed_value: int) -> void:
	_rng.seed = seed_value
	ground_y = ground
	sky_y = sky
	set_bounds(left, right)
	_x = clampf(start_x, min_x, max_x)
	_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	_place()


func set_bounds(left: float, right: float) -> void:
	min_x = left + body_size.x / 2.0
	max_x = maxf(min_x, right - body_size.x / 2.0)
	_x = clampf(_x, min_x, max_x)


## The clickable box in the strip's art-pixel space (feet at the bottom centre).
func hitbox() -> Rect2:
	var top_extra := 10.0 if _heart_left > 0.0 or hovered else 0.0
	return Rect2(position.x - body_size.x / 2.0, position.y - body_size.y - 4.0 - top_extra, body_size.x, body_size.y + 4.0 + top_extra)


func poke() -> void:
	_hop_left = HOP_SECONDS
	_heart_left = HEART_SECONDS
	clicked.emit(self)
	queue_redraw()


func _process(delta: float) -> void:
	_anim_time += delta
	if _anim_time >= 1.0 / ANIM_FPS:
		_anim_time = fmod(_anim_time, 1.0 / ANIM_FPS)
		_frame = (_frame + 1) % 4
		queue_redraw()
	if _pause_left > 0.0:
		_pause_left -= delta
	elif not hovered:
		_x += _dir * speed * delta
		if _x <= min_x or _x >= max_x:
			_x = clampf(_x, min_x, max_x)
			_dir = -_dir
		elif _rng.randf() < delta * 0.08:
			_pause_left = _rng.randf_range(1.0, 4.0)
	if _hop_left > 0.0:
		_hop_left = maxf(0.0, _hop_left - delta)
	if _heart_left > 0.0:
		_heart_left = maxf(0.0, _heart_left - delta)
		queue_redraw()
	_place()


func _place() -> void:
	var y := ground_y
	if flyer:
		y = sky_y + roundf(sin(Time.get_ticks_msec() / 700.0) * 3.0)
	if _hop_left > 0.0:
		var t := 1.0 - _hop_left / HOP_SECONDS
		y -= roundf(sin(t * PI) * 6.0)
	position = Vector2(roundf(_x), roundf(y))


func _draw() -> void:
	var w := body_size.x
	var h := body_size.y
	var walking := _pause_left <= 0.0 and not hovered
	var bob := 1 if walking and _frame % 2 == 1 else 0
	var facing := 1 if _dir > 0.0 else -1
	var outline := body_color.darkened(0.55)
	# Shadow on the ground (flyers cast theirs on the ground band too).
	var shadow_y := ground_y - position.y
	draw_rect(Rect2(-w / 2.0 + 2.0, shadow_y - 1.0, w - 4.0, 2.0), Color(0, 0, 0, 0.25))
	# Legs (walkers) or wings (flyers).
	if flyer:
		var flap := -3 if _frame % 2 == 0 else 1
		draw_rect(Rect2(-4, -h - 2 + flap, 8, 4), body_color.lightened(0.15))
		draw_rect(Rect2(-4, -h - 2 + flap, 8, 1), outline)
	else:
		var step := 1 if walking and _frame >= 2 else 0
		draw_rect(Rect2(-w / 2.0 + 3, -3, 3, 3 - step), outline)
		draw_rect(Rect2(w / 2.0 - 6, -3, 3, 3 - (1 - step if walking else 0)), outline)
	# Body, belly, tail, head, eye.
	var body := Rect2(-w / 2.0, -h - bob, w, h - 2)
	draw_rect(body.grow(1.0), outline)
	draw_rect(body, body_color)
	draw_rect(Rect2(-w / 2.0 + 3, -6 - bob, w - 6, 3), belly_color)
	var tail_x := -w / 2.0 - 4.0 if facing > 0 else w / 2.0
	draw_rect(Rect2(tail_x, -h + 3 - bob, 4, 2), body_color)
	var head_x := w / 2.0 - 6.0 if facing > 0 else -w / 2.0
	draw_rect(Rect2(head_x - 1, -h - 5 - bob, 8, 7), outline)
	draw_rect(Rect2(head_x, -h - 4 - bob, 6, 5), body_color)
	var eye_x := head_x + (3.0 if facing > 0 else 1.0)
	draw_rect(Rect2(eye_x, -h - 3 - bob, 2, 2), Color.WHITE if _frame != 3 or walking else outline)
	draw_rect(Rect2(eye_x + (1.0 if facing > 0 else 0.0), -h - 2 - bob, 1, 1), Color("1d1a2b"))
	if _heart_left > 0.0:
		_draw_heart(Vector2(0, -h - 10 - (HEART_SECONDS - _heart_left) * 4.0))
	if hovered:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(-30, -h - 8), display_name, HORIZONTAL_ALIGNMENT_CENTER, 60, 6, Color.WHITE)


func _draw_heart(at: Vector2) -> void:
	var c := Color("ff6b8a")
	var x := roundf(at.x)
	var y := roundf(at.y)
	draw_rect(Rect2(x - 3, y, 2, 1), c)
	draw_rect(Rect2(x + 1, y, 2, 1), c)
	draw_rect(Rect2(x - 3, y + 1, 6, 2), c)
	draw_rect(Rect2(x - 2, y + 3, 4, 1), c)
	draw_rect(Rect2(x - 1, y + 4, 2, 1), c)
