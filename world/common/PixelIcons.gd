class_name PixelIcons
extends RefCounted
## Small icons drawn from rectangles (placeholder art until the art pass):
## items and care actions fill a 9×9 cell, need icons a 5×5 cell. `at` is
## the cell's top-left corner; `alpha` fades an icon (disabled buttons).


static func draw_item(ci: CanvasItem, id: StringName, at: Vector2, alpha: float = 1.0) -> void:
	var x := roundf(at.x)
	var y := roundf(at.y)
	match id:
		&"pond_fish":
			var fish := _a(Color("5f8fb4"), alpha)
			ci.draw_rect(Rect2(x + 1, y + 3, 5, 3), fish)
			ci.draw_rect(Rect2(x + 2, y + 2, 3, 5), fish)
			ci.draw_rect(Rect2(x + 6, y + 2, 1, 5), fish)
			ci.draw_rect(Rect2(x + 7, y + 1, 1, 2), fish)
			ci.draw_rect(Rect2(x + 7, y + 6, 1, 2), fish)
			ci.draw_rect(Rect2(x + 2, y + 4, 1, 1), _a(Color.WHITE, alpha))
		&"sunwheat":
			var stalk := _a(Color("8a9a3c"), alpha)
			var grain := _a(Color("e0b84a"), alpha)
			ci.draw_rect(Rect2(x + 4, y + 2, 1, 6), stalk)
			for i: int in 3:
				ci.draw_rect(Rect2(x + 2, y + 1 + i * 2, 2, 1), grain)
				ci.draw_rect(Rect2(x + 5, y + 1 + i * 2, 2, 1), grain)
			ci.draw_rect(Rect2(x + 4, y + 1, 1, 1), grain)
		&"ember_pepper":
			var red := _a(Color("d0402a"), alpha)
			ci.draw_rect(Rect2(x + 3, y + 3, 3, 4), red)
			ci.draw_rect(Rect2(x + 4, y + 7, 2, 1), red)
			ci.draw_rect(Rect2(x + 3, y + 3, 1, 2), _a(Color("f08a5a"), alpha))
			ci.draw_rect(Rect2(x + 4, y + 1, 1, 2), _a(Color("3f8f5a"), alpha))
			ci.draw_rect(Rect2(x + 5, y + 1, 1, 1), _a(Color("3f8f5a"), alpha))
		&"healing_herb":
			var leaf := _a(Color("5fae4f"), alpha)
			ci.draw_rect(Rect2(x + 4, y + 1, 2, 2), leaf)
			ci.draw_rect(Rect2(x + 3, y + 2, 4, 3), leaf)
			ci.draw_rect(Rect2(x + 2, y + 4, 3, 2), leaf)
			ci.draw_rect(Rect2(x + 4, y + 3, 1, 2), _a(Color("2f6f3f"), alpha))
			ci.draw_rect(Rect2(x + 2, y + 6, 1, 2), _a(Color("2f6f3f"), alpha))
		&"journal", &"info":
			ci.draw_rect(Rect2(x + 2, y + 1, 5, 7), _a(Color("8f4f3a"), alpha))
			ci.draw_rect(Rect2(x + 3, y + 2, 3, 5), _a(Color("efe3c8"), alpha))
			ci.draw_rect(Rect2(x + 3, y + 3, 3, 1), _a(Color("b9a88a"), alpha))
			ci.draw_rect(Rect2(x + 3, y + 5, 2, 1), _a(Color("b9a88a"), alpha))
		&"feed":
			# A bowl with food heaped in it.
			ci.draw_rect(Rect2(x + 2, y + 3, 5, 2), _a(Color("e0b84a"), alpha))
			ci.draw_rect(Rect2(x + 1, y + 5, 7, 1), _a(Color("8a5a3b"), alpha))
			ci.draw_rect(Rect2(x + 2, y + 6, 5, 1), _a(Color("8a5a3b"), alpha))
			ci.draw_rect(Rect2(x + 3, y + 7, 3, 1), _a(Color("6d452d"), alpha))
		&"pet":
			_heart(ci, Vector2(x + 1, y + 2), _a(Color("e0506e"), alpha))
		&"play":
			# A striped ball.
			var ball := _a(Color("e0603c"), alpha)
			ci.draw_rect(Rect2(x + 3, y + 1, 3, 7), ball)
			ci.draw_rect(Rect2(x + 2, y + 2, 5, 5), ball)
			ci.draw_rect(Rect2(x + 1, y + 3, 7, 3), ball)
			ci.draw_rect(Rect2(x + 1, y + 4, 7, 1), _a(Color("f4e6c2"), alpha))
		&"clean":
			# A brush: handle and bristles.
			ci.draw_rect(Rect2(x + 2, y + 1, 2, 4), _a(Color("8a5a3b"), alpha))
			ci.draw_rect(Rect2(x + 1, y + 5, 6, 2), _a(Color("c99a4e"), alpha))
			for i: int in 3:
				ci.draw_rect(Rect2(x + 1 + i * 2, y + 7, 1, 1), _a(Color("6d452d"), alpha))
			ci.draw_rect(Rect2(x + 6, y + 1, 1, 1), _a(Color("9ad0f0"), alpha))
			ci.draw_rect(Rect2(x + 7, y + 3, 1, 1), _a(Color("9ad0f0"), alpha))
		_:
			# Anything else: a little pouch.
			ci.draw_rect(Rect2(x + 2, y + 3, 5, 5), _a(Color("a07850"), alpha))
			ci.draw_rect(Rect2(x + 3, y + 2, 3, 1), _a(Color("6d452d"), alpha))


static func draw_need(ci: CanvasItem, need: StringName, at: Vector2, alpha: float = 1.0) -> void:
	var x := roundf(at.x)
	var y := roundf(at.y)
	match need:
		&"hunger":
			# A drumstick.
			ci.draw_rect(Rect2(x + 1, y, 3, 3), _a(Color("c8743a"), alpha))
			ci.draw_rect(Rect2(x, y + 1, 1, 1), _a(Color("c8743a"), alpha))
			ci.draw_rect(Rect2(x + 3, y + 3, 1, 1), _a(Color("f4e6c2"), alpha))
			ci.draw_rect(Rect2(x + 4, y + 4, 1, 1), _a(Color("f4e6c2"), alpha))
		&"happiness":
			_small_heart(ci, Vector2(x, y), _a(Color("e0506e"), alpha))
		&"energy":
			var bolt := _a(Color("f2c14e"), alpha)
			ci.draw_rect(Rect2(x + 2, y, 2, 2), bolt)
			ci.draw_rect(Rect2(x + 1, y + 2, 3, 1), bolt)
			ci.draw_rect(Rect2(x + 1, y + 3, 2, 2), bolt)
		&"cleanliness":
			var drop := _a(Color("6fb3e0"), alpha)
			ci.draw_rect(Rect2(x + 2, y, 1, 1), drop)
			ci.draw_rect(Rect2(x + 1, y + 1, 3, 1), drop)
			ci.draw_rect(Rect2(x, y + 2, 5, 2), drop)
			ci.draw_rect(Rect2(x + 1, y + 4, 3, 1), drop)
		&"health":
			var cross := _a(Color("e05050"), alpha)
			ci.draw_rect(Rect2(x + 2, y, 1, 5), cross)
			ci.draw_rect(Rect2(x, y + 2, 5, 1), cross)
		_:
			ci.draw_rect(Rect2(x + 1, y + 1, 3, 3), _a(Color("b0b0b0"), alpha))


static func _heart(ci: CanvasItem, at: Vector2, c: Color) -> void:
	var x := at.x
	var y := at.y
	ci.draw_rect(Rect2(x, y, 3, 1), c)
	ci.draw_rect(Rect2(x + 4, y, 3, 1), c)
	ci.draw_rect(Rect2(x, y + 1, 7, 2), c)
	ci.draw_rect(Rect2(x + 1, y + 3, 5, 1), c)
	ci.draw_rect(Rect2(x + 2, y + 4, 3, 1), c)
	ci.draw_rect(Rect2(x + 3, y + 5, 1, 1), c)


static func _small_heart(ci: CanvasItem, at: Vector2, c: Color) -> void:
	var x := at.x
	var y := at.y
	ci.draw_rect(Rect2(x, y, 2, 1), c)
	ci.draw_rect(Rect2(x + 3, y, 2, 1), c)
	ci.draw_rect(Rect2(x, y + 1, 5, 2), c)
	ci.draw_rect(Rect2(x + 1, y + 3, 3, 1), c)
	ci.draw_rect(Rect2(x + 2, y + 4, 1, 1), c)


## 3×5 pixel digits, rows top to bottom, 3 bits each (4 = left).
const DIGITS: Array[Array] = [
	[7, 5, 5, 5, 7], [2, 6, 2, 2, 7], [7, 1, 7, 4, 7], [7, 1, 3, 1, 7], [5, 5, 7, 1, 1],
	[7, 4, 7, 1, 7], [7, 4, 7, 5, 7], [7, 1, 1, 2, 2], [7, 5, 7, 5, 7], [7, 5, 7, 1, 7],
]


## A small number whose bottom-right corner is `bottom_right`, with a dark
## edge so it reads on any icon. Numbers past 99 show as 99.
static func draw_number(ci: CanvasItem, n: int, bottom_right: Vector2, color: Color) -> void:
	var text := str(clampi(n, 0, 99))
	var width := text.length() * 4 - 1
	var x0 := bottom_right.x - width
	var y0 := bottom_right.y - 5
	var shadow := Color(0.1, 0.08, 0.06, color.a * 0.85)
	for pass_shadow: bool in [true, false]:
		for i: int in text.length():
			var rows: Array = DIGITS[int(text[i])]
			for row: int in 5:
				for col: int in 3:
					if rows[row] & (4 >> col):
						var at := Vector2(x0 + i * 4 + col, y0 + row)
						if pass_shadow:
							ci.draw_rect(Rect2(at + Vector2(1, 0), Vector2(1, 1)), shadow)
							ci.draw_rect(Rect2(at + Vector2(0, 1), Vector2(1, 1)), shadow)
						else:
							ci.draw_rect(Rect2(at, Vector2(1, 1)), color)


static func _a(c: Color, alpha: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * alpha)
