class_name FocusPanel
extends Node2D
## The focus panel (game design §3.2): a handheld at the right end of the
## strip for the one creature you're looking after. From the top: a name
## plate, a screen where the creature paces (before the first hatch, the
## egg), need meters, five rune buttons and the hotbar.
##
## Our own shape on purpose: a rounded slab with a carved plate, not an egg.
## It's a view: it reads State, and the strip routes clicks to it and calls
## State with what action_at() returns. The node's position is its top-left.

const SIZE := Vector2(80, 94)
const PLATE := Rect2(9, 2, 62, 8)
const SCREEN := Rect2(7, 13, 66, 40)
const METER_ROWS: Array[float] = [57.0, 63.0]
const METER_COLUMNS: Array[float] = [7.0, 42.0]
const METER_WIDTH: float = 26.0
const BUTTON_Y: float = 70.0
const BUTTON_SIZE := Vector2(11, 10)
const BUTTON_GAP: float = 3.0
const HOTBAR_Y: float = 82.0
const SLOT_SIZE: float = 10.0
const SLOT_GAP: float = 2.0
const SLOTS: int = 6
## (action, label) per rune button, left to right.
const BUTTONS: Array[Array] = [
	[&"feed", "Feed"],
	[&"pet", "Pet"],
	[&"play", "Play"],
	[&"clean", "Clean"],
	[&"info", "Open in the Journal"],
]
const METERS: Array[StringName] = [&"hunger", &"happiness", &"energy", &"cleanliness"]
const METER_COLORS: Dictionary[StringName, Color] = {
	&"hunger": Color("e0903c"),
	&"happiness": Color("ff6b8a"),
	&"energy": Color("f2c14e"),
	&"cleanliness": Color("6fb3e0"),
}
## Where the creature's feet are on the screen, and how far it paces.
const PORTRAIT_FEET := Vector2(33, 36)
const PORTRAIT_RANGE: float = 8.0
const PORTRAIT_SCALE: float = 2.0
## Room above the portrait's feet, and how much a creature's head, horns and
## flames add above its body (art pixels).
const PORTRAIT_ROOM: float = 33.0
const PORTRAIT_HEADROOM: float = 8.0

const OUTLINE := Color("1d2a2c")
const BODY := Color("3e7d78")
const BODY_LIGHT := Color("62a69c")
const BODY_DARK := Color("2c5b57")
const PLATE_COLOR := Color("1f3a38")
const PLATE_TEXT := Color("f3e9d2")
const GEM := Color("e0a03c")
const SCREEN_BG := Color("e3ecd3")
const SCREEN_GRASS := Color("8fbf6a")
const SCREEN_GRASS_DARK := Color("6f9f4f")
const STONE := Color("e2d3ad")
const STONE_EDGE := Color("9c8a63")
const STONE_HOVER := Color("f4e6c2")
const STONE_OFF := Color("8a9a94")
const SLOT_BG := Color("24403f")
const SLOT_SELECTED := Color("f2c14e")

## What the screen shows: a creature id, or "" for the egg in the incubator.
var creature_id: String = ""
var selected_slot: int = 0:
	set(value):
		if value != selected_slot:
			selected_slot = value
			queue_redraw()

var _screen: Node2D
var _overlay: Node2D
var _portrait: CreatureView
var _egg: IncubatorView
var _hover_button: int = -1
var _hover_slot: int = -1
var _hover_screen: bool = false
var _label: String = ""
var _needs: Dictionary[StringName, float] = {}
var _mood: StringName = &""


func _ready() -> void:
	_screen = Node2D.new()
	_screen.position = SCREEN.position
	# The screen's own drawing is the mask: the creature never spills out.
	_screen.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_screen.draw.connect(_draw_screen)
	InventoryState.items_changed.connect(func(_id: StringName, _qty: int) -> void:
		queue_redraw()
		if _hover_slot >= 0:
			_label = _slot_label(_hover_slot))
	add_child(_screen)
	_egg = IncubatorView.new()
	_egg.scale = Vector2(PORTRAIT_SCALE, PORTRAIT_SCALE)
	_egg.position = PORTRAIT_FEET + Vector2(0, 1)
	_screen.add_child(_egg)
	_overlay = Node2D.new()
	_overlay.draw.connect(_draw_overlay)
	_screen.add_child(_overlay)
	show_creature(creature_id)


func rect() -> Rect2:
	return Rect2(position, SIZE)


## Shows `id` on the screen, or the egg in the incubator for "".
func show_creature(id: String) -> void:
	creature_id = id
	if _portrait != null and (_portrait.creature_id != id or id == ""):
		_portrait.queue_free()
		_portrait = null
	if id != "" and _portrait == null:
		_portrait = CreatureView.new()
		_portrait.creature_id = id
		_portrait.tag_mode = PlaceholderCreature.TagMode.NONE
		_portrait.scale = Vector2(PORTRAIT_SCALE, PORTRAIT_SCALE)
		_portrait.sync()
		_screen.add_child(_portrait)
		_screen.move_child(_overlay, -1)
		# Positions are in the screen's pixels; the portrait draws itself at 2×
		# around them. It paces a little either side of the middle.
		var x := PORTRAIT_FEET.x
		var feet := PORTRAIT_FEET.y
		_portrait.setup(x, feet, feet - 20.0, x - PORTRAIT_RANGE - 10.0, x + PORTRAIT_RANGE + 10.0, id.hash())
	_egg.visible = id == ""
	sync()


## The portrait's zoom: 2× when it fits the screen, otherwise the largest
## step of one screen pixel that does (so it stays crisp), at least 1×.
func portrait_scale(body_height: float) -> float:
	var step := 1.0 / maxf(1.0, WindowManager.pixel_scale)
	var fit := floorf(PORTRAIT_ROOM / (body_height + PORTRAIT_HEADROOM) / step) * step
	return clampf(fit, 1.0, PORTRAIT_SCALE)


## Re-reads the shown creature's state. Cheap; call it when it changes.
func sync() -> void:
	var c := CreatureState.get_creature(creature_id)
	var needs: Dictionary[StringName, float] = {}
	var mood: StringName = &""
	if c != null:
		needs = c.needs.duplicate()
		mood = CreatureView.need_icon(c)
		if c.activity == Enums.Activity.SLEEP:
			mood = &"asleep"
		elif mood == &"" and needs.get(&"happiness", 0.0) >= 80.0:
			mood = &"happy"
		if _portrait != null:
			_portrait.sync()
			var zoom := portrait_scale(_portrait.body_size.y)
			_portrait.scale = Vector2(zoom, zoom)
	if _changed(needs) or mood != _mood:
		_mood = mood
		queue_redraw()
		_overlay.queue_redraw()
	_needs = needs


## What's under `at` (strip coordinates): {kind: &"button", action}, {kind:
## &"slot", index}, {kind: &"screen"}, {kind: &"panel"}, or {} if outside.
func action_at(at: Vector2) -> Dictionary:
	if not rect().has_point(at):
		return {}
	var local := at - position
	for i: int in BUTTONS.size():
		if _button_rect(i).has_point(local):
			return {"kind": &"button", "action": BUTTONS[i][0]}
	for i: int in SLOTS:
		if _slot_rect(i).has_point(local):
			return {"kind": &"slot", "index": i}
	if SCREEN.has_point(local):
		return {"kind": &"screen"}
	return {"kind": &"panel"}


## Highlights what's under the pointer and shows its label on the plate.
func hover(at: Vector2, inside: bool) -> void:
	var hit := action_at(at) if inside else {}
	var button := -1
	var slot := -1
	var label := ""
	match hit.get("kind", &""):
		&"button":
			for i: int in BUTTONS.size():
				if BUTTONS[i][0] == hit["action"]:
					button = i
					label = BUTTONS[i][1]
		&"slot":
			slot = hit["index"]
			label = _slot_label(slot)
	var on_screen: bool = hit.get("kind", &"") == &"screen"
	if on_screen and creature_id == "":
		label = _egg.status_text()
	if button != _hover_button or slot != _hover_slot or label != _label or on_screen != _hover_screen:
		_hover_button = button
		_hover_slot = slot
		_label = label
		_hover_screen = on_screen
		queue_redraw()


## Mirrors a reaction on the screen when `id` is the creature shown.
func react(id: String, kind: StringName) -> void:
	if _portrait == null or id != creature_id:
		return
	if kind == &"pet":
		_portrait.poke()
	else:
		_portrait.react(kind)


func is_enabled(action: StringName) -> bool:
	if action == &"info":
		return creature_id != ""
	return creature_id != "" and action in CreatureState.CARE_ACTIONS


## The hotbar's items, left to right (&"" for an empty slot).
func hotbar_items() -> Array[StringName]:
	var out: Array[StringName] = InventoryState.hotbar.slice(0, SLOTS)
	while out.size() < SLOTS:
		out.append(&"")
	return out


func selected_item() -> StringName:
	return hotbar_items()[selected_slot]


func _process(_delta: float) -> void:
	if creature_id == "" and _hover_screen:
		var text := _egg.status_text()
		if text != _label:
			_label = text
			queue_redraw()


# =============================================================================
# Drawing
# =============================================================================

func _draw() -> void:
	_draw_body()
	_draw_plate()
	_draw_bezel()
	_draw_meters()
	for i: int in BUTTONS.size():
		_draw_button(i)
	var items := hotbar_items()
	for i: int in SLOTS:
		_draw_slot(i, items[i])


func _draw_body() -> void:
	var w := SIZE.x
	var h := SIZE.y
	# A rounded slab: outline, body, a lighter top rim and a darker base.
	_rounded(Rect2(0, 0, w, h), 4, OUTLINE)
	_rounded(Rect2(1, 1, w - 2, h - 2), 3, BODY)
	draw_rect(Rect2(4, 1, w - 8, 1), BODY_LIGHT)
	draw_rect(Rect2(1, 4, 1, h - 8), BODY_LIGHT)
	draw_rect(Rect2(4, h - 2, w - 8, 1), BODY_DARK)
	draw_rect(Rect2(w - 2, 4, 1, h - 8), BODY_DARK)
	# Two amber gems beside the plate.
	draw_rect(Rect2(4, 4, 2, 2), GEM)
	draw_rect(Rect2(w - 6, 4, 2, 2), GEM)


func _draw_plate() -> void:
	draw_rect(PLATE, PLATE_COLOR)
	draw_rect(Rect2(PLATE.position.x, PLATE.end.y, PLATE.size.x, 1), BODY_LIGHT)
	var text := _label
	if text == "":
		var c := CreatureState.get_creature(creature_id)
		text = c.name if c != null else ("Egg" if _egg.egg_id() != "" else "")
	_text(Vector2(PLATE.position.x, PLATE.end.y - 2), PLATE.size.x, text, PLATE_TEXT, 6)


func _draw_bezel() -> void:
	draw_rect(SCREEN.grow(2), OUTLINE)
	draw_rect(Rect2(SCREEN.position.x - 1, SCREEN.end.y + 1, SCREEN.size.x + 2, 1), BODY_LIGHT)


func _draw_meters() -> void:
	for i: int in METERS.size():
		var need := METERS[i]
		var at := Vector2(METER_COLUMNS[i % 2], METER_ROWS[i / 2])
		var known := _needs.has(need)
		PixelIcons.draw_need(self, need, at, 1.0 if known else 0.35)
		var bar := Rect2(at.x + 7, at.y + 1, METER_WIDTH, 3)
		draw_rect(bar, OUTLINE)
		if known:
			var fill := roundf(METER_WIDTH * clampf(_needs[need], 0.0, 100.0) / 100.0)
			var color := METER_COLORS[need]
			if _needs[need] < CreatureView.LOW_NEED and int(Time.get_ticks_msec() / 500) % 2 == 0:
				color = color.lightened(0.4)
			draw_rect(Rect2(bar.position, Vector2(fill, 3)), color)


func _draw_button(i: int) -> void:
	var r := _button_rect(i)
	var action: StringName = BUTTONS[i][0]
	var enabled := is_enabled(action)
	var face := STONE_HOVER if i == _hover_button and enabled else (STONE if enabled else STONE_OFF)
	_rounded(r, 2, OUTLINE)
	_rounded(r.grow(-1), 1, face)
	draw_rect(Rect2(r.position.x + 2, r.end.y - 2, r.size.x - 4, 1), STONE_EDGE if enabled else STONE_OFF.darkened(0.2))
	PixelIcons.draw_item(self, action, r.position + Vector2(1, 0), 1.0 if enabled else 0.35)


func _draw_slot(i: int, item: StringName) -> void:
	var r := _slot_rect(i)
	var edge := SLOT_SELECTED if i == selected_slot and item != &"" else OUTLINE
	draw_rect(r, edge)
	draw_rect(r.grow(-1), SLOT_BG.lightened(0.15) if i == _hover_slot else SLOT_BG)
	if item != &"":
		var qty := InventoryState.count(item)
		PixelIcons.draw_item(self, item, r.position + Vector2(0.5, 0.5), 1.0 if qty > 0 else 0.3)
		PixelIcons.draw_number(self, qty, r.end - Vector2(1, 1), Color("fff6dd") if qty > 0 else Color(1, 1, 1, 0.4))


## The screen's background (also its clip mask): a pale glass with faint
## pixel dots and a strip of grass for the creature to stand on.
func _draw_screen() -> void:
	var size := SCREEN.size
	_screen.draw_rect(Rect2(Vector2.ZERO, size), SCREEN_BG)
	for y: int in range(2, int(size.y), 4):
		for x: int in range(2 + (y / 4) % 2 * 2, int(size.x), 4):
			_screen.draw_rect(Rect2(x, y, 1, 1), Color(0, 0, 0, 0.05))
	var ground := PORTRAIT_FEET.y
	_screen.draw_rect(Rect2(0, ground, size.x, size.y - ground), SCREEN_GRASS_DARK)
	_screen.draw_rect(Rect2(0, ground, size.x, 1), SCREEN_GRASS)
	for x: int in range(1, int(size.x), 5):
		_screen.draw_rect(Rect2(x, ground - 1, 1, 1), SCREEN_GRASS)


## Over the creature: its mood in the top-left corner, its stage top-right.
func _draw_overlay() -> void:
	var c := CreatureState.get_creature(creature_id)
	if c == null:
		return
	var stage := Enums.stage_name(c.stage)
	_overlay.draw_string(ThemeDB.fallback_font, Vector2(SCREEN.size.x - 42, 6), stage, HORIZONTAL_ALIGNMENT_RIGHT, 40, 5, Color(0.1, 0.15, 0.15, 0.75))
	match _mood:
		&"hungry":
			PixelIcons.draw_need(_overlay, &"hunger", Vector2(2, 2))
		&"sad":
			_overlay.draw_rect(Rect2(2, 2, 5, 2), Color("8a94a6"))
			_overlay.draw_rect(Rect2(3, 5, 1, 1), Color("5f8fb4"))
			_overlay.draw_rect(Rect2(5, 5, 1, 1), Color("5f8fb4"))
		&"dirty":
			PixelIcons.draw_need(_overlay, &"cleanliness", Vector2(2, 2))
		&"sick":
			PixelIcons.draw_need(_overlay, &"health", Vector2(2, 2))
		&"asleep":
			_overlay.draw_string(ThemeDB.fallback_font, Vector2(2, 7), "z z", HORIZONTAL_ALIGNMENT_LEFT, 20, 5, Color(0.2, 0.25, 0.4, 0.8))
		&"happy":
			PixelIcons.draw_need(_overlay, &"happiness", Vector2(2, 2))


func _button_rect(i: int) -> Rect2:
	var total := BUTTONS.size() * BUTTON_SIZE.x + (BUTTONS.size() - 1) * BUTTON_GAP
	var x := roundf((SIZE.x - total) / 2.0) + i * (BUTTON_SIZE.x + BUTTON_GAP)
	return Rect2(Vector2(x, BUTTON_Y), BUTTON_SIZE)


func _slot_rect(i: int) -> Rect2:
	var total := SLOTS * SLOT_SIZE + (SLOTS - 1) * SLOT_GAP
	var x := roundf((SIZE.x - total) / 2.0) + i * (SLOT_SIZE + SLOT_GAP)
	return Rect2(Vector2(x, HOTBAR_Y), Vector2(SLOT_SIZE, SLOT_SIZE))


func _slot_label(i: int) -> String:
	var item := hotbar_items()[i]
	if item == &"":
		return "Empty slot"
	var food := ContentDB.get_food(item)
	return "%s ×%d" % [food.display_name if food != null else String(item), InventoryState.count(item)]


## A rectangle with its corners cut by `r` steps (pixel-art rounding).
func _rounded(r: Rect2, radius: int, color: Color) -> void:
	for i: int in radius:
		var inset := float(radius - i)
		draw_rect(Rect2(r.position.x + inset, r.position.y + i, r.size.x - inset * 2.0, 1), color)
		draw_rect(Rect2(r.position.x + inset, r.end.y - i - 1, r.size.x - inset * 2.0, 1), color)
	draw_rect(Rect2(r.position.x, r.position.y + radius, r.size.x, r.size.y - radius * 2.0), color)


func _text(at: Vector2, width: float, text: String, color: Color, font_size: int) -> void:
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)


func _changed(needs: Dictionary[StringName, float]) -> bool:
	if needs.size() != _needs.size():
		return true
	for need: StringName in needs:
		if roundi(needs[need] / 4.0) != roundi(_needs.get(need, -100.0) / 4.0):
			return true
	return false
