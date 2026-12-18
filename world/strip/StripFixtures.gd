class_name StripFixtures
extends Node2D
## The things on the strip that aren't creatures: fish waiting in the pond,
## the auto-feeder between the habitats, Gleam lying on the ground and the
## Peddler's cart while it visits. Draws them and says what's under the
## mouse; the strip handles the clicks.

const FEEDER_SIZE := Vector2(16, 6)
const CART_RECT := Rect2(42, -17, 22, 17)  # y from the ground line
const DROP_SIZE: float = 5.0
const GOLD := Color("f2c14e")
const GOLD_LIGHT := Color("fff2a8")
const GOLD_DARK := Color("b07d1e")
const WOOD := Color("8a5a3b")
const WOOD_DARK := Color("5d3a26")
const OUTLINE := Color("2b1d14")

## Set by the strip's layout.
var ground_top: float = 0.0
var ground_y: float = 0.0
var pond: Rect2 = Rect2()
var feeder_x: float = 0.0
var segments: Array[Vector2] = []
## Where a creature stands now (strip x, or NAN): new Gleam lands there.
var creature_x: Callable = func(_id: String) -> float: return NAN
var hovered: Dictionary = {}

var _drop_x: Dictionary[String, float] = {}
var _rng := RandomNumberGenerator.new()
## Short-lived texts rising from a spot ("+3 Gleam"): {text, at, left}.
var _floats: Array[Dictionary] = []
const FLOAT_SECONDS: float = 2.0


func _ready() -> void:
	_rng.seed = 9
	EconomyState.drop_added.connect(_on_drop_added)
	EconomyState.drop_collected.connect(func(id: String, _amount: int) -> void:
		_drop_x.erase(id)
		queue_redraw())
	HabitatState.pond_changed.connect(func(_n: int) -> void: queue_redraw())
	HabitatState.feeder_changed.connect(func(_n: int) -> void: queue_redraw())
	UpgradeState.upgrade_bought.connect(func(_id: StringName) -> void: queue_redraw())
	PeddlerState.peddler_arrived.connect(queue_redraw)
	PeddlerState.peddler_left.connect(queue_redraw)


func _process(delta: float) -> void:
	for f: Dictionary in _floats:
		f["left"] = float(f["left"]) - delta
	_floats = _floats.filter(func(f: Dictionary) -> bool: return float(f["left"]) > 0.0)
	queue_redraw()  # sparkles, ripples and the bobbing cart


func float_text(at: Vector2, text: String, color: Color = Color.WHITE) -> void:
	_floats.append({"text": text, "at": at, "left": FLOAT_SECONDS, "color": color})


func drop_position(id: String) -> Vector2:
	return Vector2(_x_of_drop(id), ground_y - 6.0)


func feeder_rect() -> Rect2:
	return Rect2(feeder_x - FEEDER_SIZE.x / 2.0, ground_y - FEEDER_SIZE.y, FEEDER_SIZE.x, FEEDER_SIZE.y)


func has_feeder() -> bool:
	return UpgradeState.has(&"auto_feeder")


func cart_rect() -> Rect2:
	return Rect2(CART_RECT.position.x, ground_y + CART_RECT.position.y, CART_RECT.size.x, CART_RECT.size.y)


func drop_rect(id: String) -> Rect2:
	var x := _x_of_drop(id)
	return Rect2(x - DROP_SIZE / 2.0 - 1.0, ground_y - DROP_SIZE - 2.0, DROP_SIZE + 2.0, DROP_SIZE + 3.0)


## What's at `at`: {kind: &"drop", id} / {kind: &"pond"} / {kind: &"feeder"}
## / {kind: &"peddler"}, or {}.
func hit_at(at: Vector2) -> Dictionary:
	var ids := EconomyState.drop_ids()
	for i: int in range(ids.size() - 1, -1, -1):
		if drop_rect(ids[i]).has_point(at):
			return {"kind": &"drop", "id": ids[i]}
	if pond.grow(2.0).has_point(at):
		return {"kind": &"pond"}
	if has_feeder() and feeder_rect().grow(1.0).has_point(at):
		return {"kind": &"feeder"}
	if PeddlerState.is_here() and cart_rect().has_point(at):
		return {"kind": &"peddler"}
	return {}


## Click areas above the ground line, for the window's input shape.
func rects() -> Array[Rect2]:
	var out: Array[Rect2] = [pond.grow(2.0)]
	if has_feeder():
		out.append(feeder_rect())
	if PeddlerState.is_here():
		out.append(cart_rect())
	for id: String in EconomyState.drop_ids():
		out.append(drop_rect(id))
	return out


## A word for the thing under the mouse (shown as a tooltip-like label).
func label_for(hit: Dictionary) -> String:
	match hit.get("kind", &""):
		&"pond":
			var fish := HabitatState.pond_fish
			return "Pond: %d fish to collect" % fish if fish > 0 else "Pond: no fish yet"
		&"feeder":
			return "Feeder: %d/%d servings (click to fill)" % [HabitatState.feeder_servings(), HabitatState.FEEDER_CAPACITY]
		&"peddler":
			return "The Peddler (click to trade)"
		&"drop":
			return "%d Gleam" % int(EconomyState.get_drop(str(hit["id"])).get("amount", 0))
	return ""


func _on_drop_added(id: String) -> void:
	var d := EconomyState.get_drop(id)
	var x: float = creature_x.call(str(d.get("creature", "")))
	if not is_nan(x):
		_drop_x[id] = x + _rng.randf_range(-4.0, 4.0)
	queue_redraw()


func _x_of_drop(id: String) -> float:
	if not _drop_x.has(id):
		# Loaded from a save: somewhere in its habitat.
		var d := EconomyState.get_drop(id)
		var segment := clampi(int(d.get("segment", 0)), 0, maxi(0, segments.size() - 1))
		var span := segments[segment] if not segments.is_empty() else Vector2(40, 200)
		_drop_x[id] = roundf(_rng.randf_range(span.x + 6.0, span.y - 6.0))
	return _drop_x[id]


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	_draw_pond_fish(t)
	if has_feeder():
		_draw_feeder()
	if PeddlerState.is_here():
		_draw_cart(t)
	for id: String in EconomyState.drop_ids():
		_draw_drop(id, t)
	var font := ThemeDB.fallback_font
	for f: Dictionary in _floats:
		var age := 1.0 - float(f["left"]) / FLOAT_SECONDS
		var at: Vector2 = f["at"]
		var text := str(f["text"])
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var color: Color = f["color"]
		color.a = 1.0 - age * age
		var pos := Vector2(roundf(at.x - width / 2.0), roundf(at.y - 4.0 - age * 10.0))
		draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0, color.a * 0.6))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)
	if not hovered.is_empty():
		_draw_label(label_for(hovered))


func _draw_pond_fish(t: float) -> void:
	var fish := HabitatState.pond_fish
	for i: int in fish:
		var fx := pond.position.x + 5.0 + i * (pond.size.x - 10.0) / maxf(1.0, HabitatState.POND_CAP - 1)
		var jump := maxf(0.0, sin(t * 2.2 + i * 1.7)) * 3.0 if i == fish - 1 else 0.0
		var fy := pond.position.y + 2.0 - roundf(jump)
		draw_rect(Rect2(fx - 2, fy, 4, 2), Color("e0903c"))
		draw_rect(Rect2(fx + 2, fy - (1 if jump > 0.0 else 0), 1, 3), Color("c0702c"))
		draw_rect(Rect2(fx - 2, fy, 1, 1), Color("1d1a2b"))


func _draw_feeder() -> void:
	var r := feeder_rect()
	draw_rect(Rect2(r.position.x - 1, r.position.y - 1, r.size.x + 2, r.size.y + 1), OUTLINE)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y), WOOD)
	draw_rect(Rect2(r.position.x + 1, r.position.y + 1, r.size.x - 2, 2), WOOD_DARK)
	# Food heaped by how full it is: fish orange, grain gold, pepper red.
	var colors: Dictionary[StringName, Color] = {&"pond_fish": Color("e0903c"), &"sunwheat": Color("e8c860"), &"ember_pepper": Color("d0402a")}
	var slot := 0
	for id: StringName in HabitatState.feeder:
		for n: int in HabitatState.feeder[id]:
			var x := r.position.x + 1.0 + (slot % 7) * 2.0
			var y := r.position.y + 1.0 - (slot / 7)
			draw_rect(Rect2(x, y, 2, 1), colors.get(id, Color("9a8a6a")))
			slot += 1
	draw_rect(Rect2(r.position.x + 1, r.end.y - 1, 2, 1), WOOD_DARK)
	draw_rect(Rect2(r.end.x - 3, r.end.y - 1, 2, 1), WOOD_DARK)


## A little covered wagon with a hooded Peddler beside it.
func _draw_cart(t: float) -> void:
	var r := cart_rect()
	var x := r.position.x
	var base := r.end.y
	draw_rect(Rect2(x + 1, base - 9, 15, 5), OUTLINE)
	draw_rect(Rect2(x + 2, base - 8, 13, 3), WOOD)
	draw_rect(Rect2(x + 2, base - 15, 13, 7), Color("efe3c8"))
	draw_rect(Rect2(x + 1, base - 16, 15, 1), OUTLINE)
	draw_rect(Rect2(x + 1, base - 15, 1, 7), OUTLINE)
	draw_rect(Rect2(x + 15, base - 15, 1, 7), OUTLINE)
	for stripe: int in 3:
		draw_rect(Rect2(x + 4 + stripe * 4, base - 15, 2, 7), Color("c8553a"))
	for wheel: float in [x + 3.0, x + 11.0]:
		draw_rect(Rect2(wheel, base - 4, 4, 4), OUTLINE)
		draw_rect(Rect2(wheel + 1, base - 3, 2, 2), WOOD_DARK)
	var bob := roundf(sin(t * 1.5))
	var px := x + 17.0
	draw_rect(Rect2(px, base - 9 - bob, 5, 9 + bob), Color("4f5f8a"))
	draw_rect(Rect2(px + 1, base - 8 - bob, 3, 2), Color("f0c8a0"))
	draw_rect(Rect2(px - 1, base - 10 - bob, 7, 2), Color("3a4670"))
	draw_rect(Rect2(px + 2, base - 7 - bob, 1, 1), OUTLINE)


func _draw_drop(id: String, t: float) -> void:
	var x := _x_of_drop(id)
	var amount := int(EconomyState.get_drop(id).get("amount", 1))
	var big := amount >= 3
	var size := 5 if big else 3
	var y := ground_y - size - 1.0 - roundf(maxf(0.0, sin(t * 2.0 + x)) * 1.0)
	var left := roundf(x - size / 2.0)
	draw_rect(Rect2(left + 1, y, size - 2, size), GOLD_DARK)
	draw_rect(Rect2(left, y + 1, size, size - 2), GOLD_DARK)
	draw_rect(Rect2(left + 1, y + 1, size - 2, size - 2), GOLD)
	draw_rect(Rect2(left + 1, y + 1, 1, 1), GOLD_LIGHT)
	if fmod(t + x * 0.37, 3.0) < 0.25:
		draw_rect(Rect2(left + size, y - 2, 1, 1), GOLD_LIGHT)


func _draw_label(text: String) -> void:
	if text == "":
		return
	var font := ThemeDB.fallback_font
	var size := 8
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var anchor := get_local_mouse_position()
	var x := clampf(anchor.x - width / 2.0, 2.0, Vector2(WindowManager.virtual_size).x - width - 90.0)
	var y := ground_top - 14.0
	draw_rect(Rect2(x - 2, y - 7, width + 4, 10), Color(0.08, 0.1, 0.12, 0.8))
	draw_string(font, Vector2(x, y + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)
