class_name PlaceholderCreature
extends Node2D
## A stand-in creature for M0–M3 (technical design §10.2: systems never wait
## for art). Drawn from rectangles in art pixels; walks the ground band or, as
## a flyer, drifts through the sky band. The node's position is its feet.
## It knows nothing about game state; CreatureView feeds it what to show.

signal clicked(creature: PlaceholderCreature)

## Name tags (game design §3.1): always shown like stream avatars, only on
## hover, or never (the focus panel's copy).
enum TagMode { NONE, HOVER, ALWAYS }

const ANIM_FPS: float = 6.0
const HOP_SECONDS: float = 0.45
const HEART_SECONDS: float = 1.2
const REACT_SECONDS: float = 1.2
const FLOAT_TEXT_SECONDS: float = 3.0
## While playing it hops this often.
const PLAY_HOP_EVERY: float = 0.9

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
## The creature in the focus panel: its name tag is gold.
var focused: bool = false:
	set(value):
		if value != focused:
			focused = value
			queue_redraw()
var tag_mode: TagMode = TagMode.ALWAYS
## Stops walking (it still faces and blinks).
var stand_still: bool = false
## What its body shows: &"" (normal), &"sleep" (lying down, eyes shut, z's),
## &"play" (hopping about), &"stay" (standing still: eating, bathing),
## &"slow" (sulking or sick).
var pose: StringName = &"":
	set(value):
		if value != pose:
			pose = value
			queue_redraw()
## Walking speed multiplier (traits).
var speed_factor: float = 1.0
## Somewhere to walk to and stay (the pond, the feeder); NAN when none.
## It may lie outside the walking range; afterwards it walks back in.
var target_x: float = NAN
## The head's colour, if it differs from the body (a griffin's white head).
var head_color: Color = Color(0, 0, 0, 0)
## &"" or &"hungry" / &"sad": a thought bubble above the head.
var status_icon: StringName = &"":
	set(value):
		if value != status_icon:
			status_icon = value
			queue_redraw()
## Shown after the name on hover, e.g. "Child".
var subtitle: String = ""

var _x: float = 0.0
var _dir: float = 1.0
var _anim_time: float = 0.0
var _frame: int = 0
var _hop_left: float = 0.0
var _heart_left: float = 0.0
var _pause_left: float = 0.0
var _area_left: float = 0.0
var _area_right: float = 100.0
var _react: StringName = &""
var _react_left: float = 0.0
var _float_text: String = ""
var _float_left: float = 0.0
var _play_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(start_x: float, ground: float, sky: float, left: float, right: float, seed_value: int) -> void:
	_rng.seed = seed_value
	ground_y = ground
	sky_y = sky
	set_bounds(left, right)
	_x = clampf(start_x, min_x, max_x)
	_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	_place()


## The walking range. A creature outside it (moved to another habitat, back
## from the pond) walks back in rather than jumping.
func set_bounds(left: float, right: float) -> void:
	_area_left = left
	_area_right = right
	min_x = left + body_size.x / 2.0
	max_x = maxf(min_x, right - body_size.x / 2.0)


## Call after changing body_size: re-fits the walking range.
func refresh_bounds() -> void:
	set_bounds(_area_left, _area_right)


## The clickable box in the strip's art-pixel space (feet at the bottom centre).
## The head sticks out 5 px above the body.
func hitbox() -> Rect2:
	return Rect2(position.x - body_size.x / 2.0 - 1.0, position.y - body_size.y - 5.0, body_size.x + 2.0, body_size.y + 5.0)


func poke() -> void:
	_hop_left = HOP_SECONDS
	_heart_left = HEART_SECONDS
	clicked.emit(self)
	queue_redraw()


## A short reaction: &"eat" (hop and crumbs), &"refuse" (a shake), &"grow"
## (sparkles), &"hatch" (a shell puff).
func react(kind: StringName) -> void:
	_react = kind
	_react_left = REACT_SECONDS
	if kind == &"eat" or kind == &"grow" or kind == &"play":
		_hop_left = HOP_SECONDS
	queue_redraw()


func float_text(text: String) -> void:
	_float_text = text
	_float_left = FLOAT_TEXT_SECONDS
	queue_redraw()


func _process(delta: float) -> void:
	_anim_time += delta
	if _anim_time >= 1.0 / ANIM_FPS:
		_anim_time = fmod(_anim_time, 1.0 / ANIM_FPS)
		_frame = (_frame + 1) % 4
		queue_redraw()
	if pose == &"play":
		_play_timer += delta
		if _play_timer >= PLAY_HOP_EVERY:
			_play_timer = 0.0
			_hop_left = HOP_SECONDS
	var pace := speed * speed_factor * (1.6 if pose == &"play" else (0.5 if pose == &"slow" else 1.0))
	var moving := not hovered and not stand_still and pose != &"sleep" and pose != &"stay" and pose != &"bathe"
	if not is_nan(target_x) and not stand_still and pose != &"sleep":
		var dx := target_x - _x
		if absf(dx) > 0.5:
			_dir = signf(dx)
			_x += _dir * minf(absf(dx), pace * delta)
	elif _pause_left > 0.0 and pose != &"play":
		_pause_left -= delta
	elif moving:
		_x += _dir * pace * delta
		if _x <= min_x and _dir < 0.0:
			_dir = 1.0
		elif _x >= max_x and _dir > 0.0:
			_dir = -1.0
		elif _x > min_x and _x < max_x and _rng.randf() < delta * 0.08:
			_pause_left = _rng.randf_range(1.0, 4.0)
	if _hop_left > 0.0:
		_hop_left = maxf(0.0, _hop_left - delta)
	if _heart_left > 0.0:
		_heart_left = maxf(0.0, _heart_left - delta)
		queue_redraw()
	if _react_left > 0.0:
		_react_left = maxf(0.0, _react_left - delta)
		queue_redraw()
	if _float_left > 0.0:
		_float_left = maxf(0.0, _float_left - delta)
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
	var lying := pose == &"sleep"
	var walking := _pause_left <= 0.0 and not hovered and not stand_still and not lying and pose != &"stay" and pose != &"bathe"
	var bob := 1 if walking and _frame % 2 == 1 else 0
	if lying:
		bob = -3  # the whole body sinks to the ground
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
	elif not lying:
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
	if _react == &"refuse" and _react_left > 0.0:
		facing = 1 if int(_react_left * 8.0) % 2 == 0 else -1
	var head_x := w / 2.0 - 6.0 if facing > 0 else -w / 2.0
	draw_rect(Rect2(head_x - 1, -h - 5 - bob, 8, 7), outline)
	draw_rect(Rect2(head_x, -h - 4 - bob, 6, 5), head_color if head_color.a > 0.0 else body_color)
	var eye_x := head_x + (3.0 if facing > 0 else 1.0)
	if lying:
		draw_rect(Rect2(eye_x, -h - 2 - bob, 2, 1), outline)
		_draw_sleep_z(head_x + (8.0 if facing > 0 else -4.0), -h - 6.0 - bob)
	else:
		draw_rect(Rect2(eye_x, -h - 3 - bob, 2, 2), Color.WHITE if _frame != 3 or walking else outline)
		draw_rect(Rect2(eye_x + (1.0 if facing > 0 else 0.0), -h - 2 - bob, 1, 1), Color("1d1a2b"))
	if _heart_left > 0.0:
		_draw_heart(Vector2(0, -h - 10 - (HEART_SECONDS - _heart_left) * 4.0))
	_draw_details(w, h, bob, facing, outline)
	if pose == &"bathe":
		_draw_bath(w)
	if _react_left > 0.0:
		_draw_reaction(h)
	if tag_mode == TagMode.NONE:
		return
	var font := ThemeDB.fallback_font
	var tag_shown := tag_mode == TagMode.ALWAYS or hovered
	if _float_left > 0.0:
		var rise := (FLOAT_TEXT_SECONDS - _float_left) * 2.0
		_draw_text(font, Vector2(-40, -h - 9 - rise), _float_text, Color("ffe08a"))
	elif tag_shown:
		var label := display_name if not hovered or subtitle == "" else "%s · %s" % [display_name, subtitle]
		_draw_text(font, Vector2(-40, -h - 9), label, Color("ffd257") if focused else Color.WHITE)
	if status_icon != &"" and _heart_left <= 0.0 and _float_left <= 0.0 and not hovered:
		# Above the name tag when there is one.
		_draw_bubble(Vector2(0 if facing > 0 else -2, -h - (25 if tag_shown else 14)))


## Extra parts drawn over the body (horns, wings); subclasses add them.
func _draw_details(_w: int, _h: int, _bob: int, _facing: int, _outline: Color) -> void:
	pass


## Pond water around the legs, and a few rising bubbles.
func _draw_bath(w: int) -> void:
	draw_rect(Rect2(-w / 2.0 - 3.0, -3, w + 6.0, 3), Color(0.35, 0.6, 0.85, 0.75))
	draw_rect(Rect2(-w / 2.0 - 3.0, -3, w + 6.0, 1), Color(0.7, 0.88, 1.0, 0.9))
	var t := fmod(Time.get_ticks_msec() / 1000.0, 1.5) / 1.5
	for i: int in 3:
		var phase := fmod(t + i / 3.0, 1.0)
		draw_rect(Rect2(roundf(-w / 3.0 + i * w / 3.0), roundf(-4.0 - phase * 8.0), 1, 1), Color(0.8, 0.93, 1.0, 1.0 - phase))


## Two small z's drifting up from a sleeper.
func _draw_sleep_z(x: float, y: float) -> void:
	var t := fmod(Time.get_ticks_msec() / 1000.0, 2.0) / 2.0
	for i: int in 2:
		var phase := fmod(t + i * 0.5, 1.0)
		var zx := roundf(x + phase * 3.0 + i * 2.0)
		var zy := roundf(y - phase * 6.0 - i * 2.0)
		var c := Color(1.0, 1.0, 1.0, 1.0 - phase)
		draw_rect(Rect2(zx, zy, 4, 1), c)
		draw_rect(Rect2(zx + 2, zy + 1, 1, 1), c)
		draw_rect(Rect2(zx + 1, zy + 2, 1, 1), c)
		draw_rect(Rect2(zx, zy + 3, 4, 1), c)


func _draw_text(font: Font, at: Vector2, text: String, color: Color) -> void:
	draw_string(font, at + Vector2(0, 1), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 6, Color(0, 0, 0, 0.7))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 80, 6, color)


func _draw_reaction(h: int) -> void:
	var t := 1.0 - _react_left / REACT_SECONDS
	match _react:
		&"eat":
			var crumb := Color("e8c890")
			for i: int in 3:
				var dx := -4.0 + i * 4.0 + t * (i - 1) * 4.0
				draw_rect(Rect2(dx, -4.0 - roundf(sin(t * PI) * (3.0 + i)), 1, 1), crumb)
		&"refuse":
			var x_col := Color("f0f0f0")
			var y := -h - 9.0
			for i: int in 3:
				draw_rect(Rect2(-1 + i - 1, y + i, 1, 1), x_col)
				draw_rect(Rect2(1 - i + 1, y + i, 1, 1), x_col)
		&"clean":
			var bubble := Color("bfe6ff")
			for i: int in 4:
				var bx := -6.0 + i * 4.0
				draw_rect(Rect2(bx, roundf(-h / 2.0 - t * 8.0 - (i % 2) * 3.0), 2, 2), bubble)
		&"grow", &"hatch":
			var spark := Color("fff2a8")
			for i: int in 6:
				var angle := TAU * i / 6.0 + t * 2.0
				var radius := 4.0 + t * 10.0
				draw_rect(Rect2(roundf(cos(angle) * radius), roundf(-h / 2.0 + sin(angle) * radius * 0.6), 1, 1), spark)


func _draw_bubble(at: Vector2) -> void:
	var edge := Color("3b2f2a")
	var fill := Color("fbf6e9")
	var x := roundf(at.x)
	var y := roundf(at.y)
	draw_rect(Rect2(x - 4, y - 1, 9, 8), edge)
	draw_rect(Rect2(x - 3, y, 7, 6), fill)
	draw_rect(Rect2(x - 1, y + 7, 2, 1), edge)
	draw_rect(Rect2(x - 2, y + 9, 1, 1), edge)
	match status_icon:
		&"hungry":
			var fish := Color("5f8fb4")
			draw_rect(Rect2(x - 2, y + 2, 4, 2), fish)
			draw_rect(Rect2(x + 2, y + 1, 1, 4), fish)
			draw_rect(Rect2(x - 1, y + 2, 1, 1), Color.WHITE)
		&"sad":
			var cloud := Color("8a94a6")
			draw_rect(Rect2(x - 2, y + 1, 5, 2), cloud)
			draw_rect(Rect2(x - 1, y + 4, 1, 1), Color("5f8fb4"))
			draw_rect(Rect2(x + 1, y + 4, 1, 1), Color("5f8fb4"))
		&"dirty":
			var mud := Color("8a5a3b")
			draw_rect(Rect2(x - 2, y + 2, 3, 2), mud)
			draw_rect(Rect2(x + 1, y + 1, 2, 2), mud)
			draw_rect(Rect2(x, y + 4, 1, 1), mud)
		&"sick":
			var cross := Color("d05050")
			draw_rect(Rect2(x, y + 1, 1, 5), cross)
			draw_rect(Rect2(x - 2, y + 3, 5, 1), cross)


func _draw_heart(at: Vector2) -> void:
	var c := Color("ff6b8a")
	var x := roundf(at.x)
	var y := roundf(at.y)
	draw_rect(Rect2(x - 3, y, 2, 1), c)
	draw_rect(Rect2(x + 1, y, 2, 1), c)
	draw_rect(Rect2(x - 3, y + 1, 6, 2), c)
	draw_rect(Rect2(x - 2, y + 3, 4, 1), c)
	draw_rect(Rect2(x - 1, y + 4, 2, 1), c)
