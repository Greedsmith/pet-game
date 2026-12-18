class_name CareBar
extends Node2D
## A small row of buttons above the selected creature: feed (one button per
## food), and open the Journal on that creature. Two thin bars under the
## buttons show Hunger and Happiness. The strip routes clicks here.

const BUTTON: float = 9.0
const GAP: float = 1.0
const BARS: float = 4.0
## (action id, label) per button, left to right.
const ACTIONS: Array[Array] = [
	[&"pond_fish", "Feed pond fish"],
	[&"sunwheat", "Feed sunwheat"],
	[&"journal", "Open in the Journal"],
]

var creature_id: String = ""
var hovered_index: int = -1:
	set(value):
		if value != hovered_index:
			hovered_index = value
			queue_redraw()

var _hunger: float = 0.0
var _happiness: float = 0.0


func size() -> Vector2:
	return Vector2(ACTIONS.size() * (BUTTON + GAP) + GAP, BUTTON + GAP * 2.0 + BARS)


## Placed with its bottom centre at `anchor` (above the creature's head).
func place(anchor: Vector2, strip_width: float) -> void:
	var s := size()
	position = Vector2(roundf(clampf(anchor.x - s.x / 2.0, 1.0, strip_width - s.x - 1.0)), roundf(anchor.y - s.y))


## The clickable area (with its 1 px border).
func rect() -> Rect2:
	if not visible:
		return Rect2()
	return Rect2(position - Vector2.ONE, size() + Vector2(2, 2))


func button_rect(i: int) -> Rect2:
	return Rect2(position + Vector2(GAP + i * (BUTTON + GAP), GAP), Vector2(BUTTON, BUTTON))


func button_at(at: Vector2) -> int:
	if not visible:
		return -1
	for i: int in ACTIONS.size():
		if button_rect(i).has_point(at):
			return i
	return -1


func action(i: int) -> StringName:
	return ACTIONS[i][0]


func sync() -> void:
	var c := CreatureState.get_creature(creature_id)
	if c == null:
		return
	var hunger: float = c.needs.get(&"hunger", 0.0)
	var happiness: float = c.needs.get(&"happiness", 0.0)
	if roundi(hunger / 4.0) != roundi(_hunger / 4.0) or roundi(happiness / 4.0) != roundi(_happiness / 4.0):
		queue_redraw()
	_hunger = hunger
	_happiness = happiness


func _draw() -> void:
	var s := size()
	var edge := Color("3b2f2a")
	draw_rect(Rect2(Vector2(-1, -1), s + Vector2(2, 2)), edge)
	draw_rect(Rect2(Vector2.ZERO, s), Color("fbf6e9"))
	for i: int in ACTIONS.size():
		var r := Rect2(Vector2(GAP + i * (BUTTON + GAP), GAP), Vector2(BUTTON, BUTTON))
		draw_rect(r, Color("f2d9a0") if i == hovered_index else Color("eee2c6"))
		_draw_icon(ACTIONS[i][0], r.position)
	var bars_y := BUTTON + GAP * 2.0
	var width := s.x - 2.0
	draw_rect(Rect2(1, bars_y, width, 1), Color(0, 0, 0, 0.2))
	draw_rect(Rect2(1, bars_y, roundf(width * _hunger / 100.0), 1), Color("e0903c"))
	draw_rect(Rect2(1, bars_y + 2, width, 1), Color(0, 0, 0, 0.2))
	draw_rect(Rect2(1, bars_y + 2, roundf(width * _happiness / 100.0), 1), Color("ff6b8a"))
	if hovered_index >= 0:
		var font := ThemeDB.fallback_font
		var text: String = ACTIONS[hovered_index][1]
		draw_string(font, Vector2(s.x / 2.0 - 40, -3 + 1), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 6, Color(0, 0, 0, 0.7))
		draw_string(font, Vector2(s.x / 2.0 - 40, -3), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 6, Color.WHITE)


func _draw_icon(id: StringName, at: Vector2) -> void:
	var x := at.x
	var y := at.y
	match id:
		&"pond_fish":
			var fish := Color("5f8fb4")
			draw_rect(Rect2(x + 1, y + 3, 5, 3), fish)
			draw_rect(Rect2(x + 2, y + 2, 3, 5), fish)
			draw_rect(Rect2(x + 6, y + 2, 1, 5), fish)
			draw_rect(Rect2(x + 7, y + 1, 1, 2), fish)
			draw_rect(Rect2(x + 7, y + 6, 1, 2), fish)
			draw_rect(Rect2(x + 2, y + 4, 1, 1), Color.WHITE)
		&"sunwheat":
			var stalk := Color("8a9a3c")
			var grain := Color("e0b84a")
			draw_rect(Rect2(x + 4, y + 2, 1, 6), stalk)
			for i: int in 3:
				draw_rect(Rect2(x + 2, y + 1 + i * 2, 2, 1), grain)
				draw_rect(Rect2(x + 5, y + 1 + i * 2, 2, 1), grain)
			draw_rect(Rect2(x + 4, y + 1, 1, 1), grain)
		&"journal":
			var cover := Color("8f4f3a")
			draw_rect(Rect2(x + 2, y + 1, 5, 7), cover)
			draw_rect(Rect2(x + 3, y + 2, 3, 5), Color("efe3c8"))
			draw_rect(Rect2(x + 3, y + 3, 3, 1), Color("b9a88a"))
			draw_rect(Rect2(x + 3, y + 5, 2, 1), Color("b9a88a"))
