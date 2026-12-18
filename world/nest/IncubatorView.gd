class_name IncubatorView
extends Node2D
## The incubator on the strip: a straw nest with the egg in it. A ready egg
## wobbles; clicking it hatches it (Q16). The node's position is the nest's
## bottom centre. It reads EggState and never changes it itself.

const NEST_WIDTH: float = 18.0
const EGG_SIZE := Vector2(8, 10)
const WOBBLE_EVERY: float = 2.5
const PUFF_SECONDS: float = 0.8

var index: int = 0
var hovered: bool = false:
	set(value):
		if value != hovered:
			hovered = value
			queue_redraw()

var _egg_id: String = ""
var _ready_egg: bool = false
var _progress: float = 0.0
var _time: float = 0.0
var _puff_left: float = 0.0
var _puff_color: Color = Color.WHITE


func _ready() -> void:
	EggState.egg_changed.connect(func(_id: String) -> void: sync())
	EggState.egg_added.connect(func(_id: String) -> void: sync())
	EggState.egg_hatched.connect(_on_hatched)
	sync()


func sync() -> void:
	var egg := EggState.egg_in_incubator(index)
	var was := "%s|%s|%d" % [_egg_id, _ready_egg, roundi(_progress * 18.0)]
	_egg_id = egg.id if egg != null else ""
	_ready_egg = egg != null and egg.state == Enums.EggState.READY
	_progress = clampf(egg.progress_hours / egg.needed_hours, 0.0, 1.0) if egg != null else 0.0
	if was != "%s|%s|%d" % [_egg_id, _ready_egg, roundi(_progress * 18.0)]:
		queue_redraw()


func egg_id() -> String:
	return _egg_id


func is_ready_to_hatch() -> bool:
	return _ready_egg


func hitbox() -> Rect2:
	return Rect2(position.x - NEST_WIDTH / 2.0, position.y - EGG_SIZE.y - 5.0, NEST_WIDTH, EGG_SIZE.y + 7.0)


## "Ready to hatch!", "Hatching in 12 min", ...
func status_text() -> String:
	if _egg_id == "":
		return "Empty incubator"
	if _ready_egg:
		return "Ready! Click to hatch"
	var real_seconds := EggState.hours_left(_egg_id) * 3600.0 / maxf(SimClock.speed * EggState.incubation_rate(), 0.001)
	return "Hatching in %s" % TimeText.duration(real_seconds)


func _process(delta: float) -> void:
	_time += delta
	if _ready_egg or _puff_left > 0.0:
		_puff_left = maxf(0.0, _puff_left - delta)
		queue_redraw()
	if hovered and not _ready_egg and _egg_id != "" and fmod(_time, 1.0) < delta:
		queue_redraw()


func _on_hatched(egg: String, _creature_id: String) -> void:
	if egg == _egg_id or _egg_id == "":
		_puff_left = PUFF_SECONDS
		_puff_color = Color("efe3c8")
	sync()
	queue_redraw()


func _draw() -> void:
	var straw := Color("c99a4e")
	var straw_dark := Color("8f6a33")
	var w := NEST_WIDTH
	# The egg sits in the nest's hollow.
	if _egg_id != "":
		var egg := EggState.get_egg(_egg_id)
		var species := ContentDB.get_species(egg.species_id) if egg != null else null
		var base := species.egg_base if species != null else Color("efe3c8")
		var spots := species.egg_spots if species != null else Color("c08040")
		var shake := 0.0
		if _ready_egg and fmod(_time, WOBBLE_EVERY) < 0.6:
			shake = 1.0 if int(_time * 10.0) % 2 == 0 else -1.0
		_draw_egg(Vector2(shake, -4.0), base, spots)
		if _ready_egg:
			var glow := Color(1.0, 0.92, 0.55, 0.35 + 0.25 * sin(_time * 4.0))
			draw_rect(Rect2(-6, -16, 1, 1), glow)
			draw_rect(Rect2(5, -13, 1, 1), glow)
			draw_rect(Rect2(-1, -18, 1, 1), glow)
	# Nest: a straw bowl in front of the egg's bottom.
	draw_rect(Rect2(-w / 2.0, -5, w, 1), straw_dark)
	draw_rect(Rect2(-w / 2.0, -4, w, 3), straw)
	draw_rect(Rect2(-w / 2.0 + 1, -1, w - 2, 1), straw_dark)
	for x: int in range(int(-w / 2.0) + 1, int(w / 2.0) - 1, 3):
		draw_rect(Rect2(x, -4 + (x & 1), 2, 1), straw_dark)
	# Incubation progress: a thin warm line under the nest.
	if _egg_id != "" and not _ready_egg:
		draw_rect(Rect2(-w / 2.0, 1, w, 1), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(-w / 2.0, 1, roundf(w * _progress), 1), Color("f0a040"))
	if _puff_left > 0.0:
		var t := 1.0 - _puff_left / PUFF_SECONDS
		for i: int in 5:
			var angle := PI + PI * i / 4.0
			var r := 3.0 + t * 9.0
			draw_rect(Rect2(roundf(cos(angle) * r), roundf(-8.0 + sin(angle) * r), 2, 1), _puff_color)
	if hovered:
		var font := ThemeDB.fallback_font
		var text := status_text()
		draw_string(font, Vector2(-40, -EGG_SIZE.y - 6 + 1), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 6, Color(0, 0, 0, 0.7))
		draw_string(font, Vector2(-40, -EGG_SIZE.y - 6), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 6, Color.WHITE)


func _draw_egg(bottom: Vector2, base: Color, spots: Color) -> void:
	var edge := base.darkened(0.6)
	var x := roundf(bottom.x)
	var y := roundf(bottom.y)
	# Rows from the bottom up: (half width, height) make an egg shape.
	var rows: Array[Vector2] = [Vector2(2, 1), Vector2(3, 1), Vector2(4, 4), Vector2(3, 2), Vector2(2, 1), Vector2(1, 1)]
	var top := y
	for row: Vector2 in rows:
		top -= row.y
		draw_rect(Rect2(x - row.x - 1, top, row.x * 2 + 2, row.y), edge)
	top = y
	for row: Vector2 in rows:
		top -= row.y
		draw_rect(Rect2(x - row.x, top, row.x * 2, row.y), base)
	draw_rect(Rect2(x - 2, y - 6, 2, 1), spots)
	draw_rect(Rect2(x + 1, y - 4, 1, 2), spots)
	draw_rect(Rect2(x - 1, y - 9, 1, 1), spots)
