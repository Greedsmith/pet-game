extends Node2D
## The desktop strip (main scene). In M0 it's a window test: a ground band,
## placeholder creatures, the corner handle, and a diagnostics panel.
##
## Mouse: left-click a creature to poke it; left-click the handle (bottom-left
## egg) or right-click the ground to show or hide the M0 panel. In click-through
## mode only the handle receives clicks; clicking it switches back.

const GROUND_HEIGHT: int = 22
## How often the click polygon is rebuilt; it is only sent when it changed.
const PASSTHROUGH_INTERVAL: float = 0.25
const HANDLE_RECT := Rect2(3, 0, 10, 12)  # y is set from the ground line
const GRASS := Color("6fae4f")
const GRASS_DARK := Color("4f8a3c")
const SOIL := Color("8a5a3b")
const SOIL_DARK := Color("6d452d")

var ground_top: float = 0.0
var show_outline: bool = false
var clicks_creature: int = 0
var clicks_ground: int = 0

var _creatures: Array[PlaceholderCreature] = []
var _panel: M0Panel
var _handle: Rect2 = HANDLE_RECT
var _passthrough_timer: float = 0.0


func _ready() -> void:
	_spawn_creatures()
	_panel = M0Panel.new()
	_panel.strip = self
	_panel.visible = WindowManager.options.has("m0-panel")
	add_child(_panel)
	WindowManager.layout_changed.connect(_layout)
	WindowManager.strip_mode_changed.connect(_on_strip_mode_changed)
	_layout()


func _process(delta: float) -> void:
	var hovered: PlaceholderCreature = _creature_at(get_local_mouse_position()) if _mouse_in_window() else null
	for c: PlaceholderCreature in _creatures:
		c.hovered = c == hovered
	_passthrough_timer += delta
	if _passthrough_timer >= PASSTHROUGH_INTERVAL:
		_passthrough_timer = 0.0
		_send_passthrough()
	if show_outline:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	var at := get_local_mouse_position()
	if _handle.has_point(at):
		if WindowManager.click_through:
			WindowManager.set_click_through(false)
		else:
			_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()
		return
	if WindowManager.click_through:
		return
	var creature := _creature_at(at)
	if creature != null and mb.button_index == MOUSE_BUTTON_LEFT:
		clicks_creature += 1
		creature.poke()
	elif at.y >= ground_top:
		clicks_ground += 1
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_panel.visible = not _panel.visible
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var size := Vector2(WindowManager.virtual_size)
	var width := size.x
	draw_rect(Rect2(0, ground_top + 3, width, size.y - ground_top - 3), SOIL)
	for x: int in range(0, int(width), 7):
		draw_rect(Rect2(x + 2, ground_top + 8 + (x % 3) * 4, 2, 1), SOIL_DARK)
	draw_rect(Rect2(0, ground_top, width, 4), GRASS)
	for x: int in range(0, int(width), 5):
		draw_rect(Rect2(x, ground_top - 1 - (x % 2), 1, 1 + (x % 2)), GRASS_DARK)
	_draw_handle()
	if show_outline and WindowManager.virtual_polygon.size() >= 2:
		var closed := WindowManager.virtual_polygon.duplicate()
		closed.append(closed[0])
		draw_polyline(closed, Color(1, 0.25, 0.6, 0.9), 1.0)


func _draw_handle() -> void:
	var r := _handle
	var shell := Color("f3ead2") if not WindowManager.click_through else Color("cfc6e8")
	draw_rect(Rect2(r.position.x + 2, r.position.y, r.size.x - 4, 1), Color("3b2f2a"))
	draw_rect(Rect2(r.position.x + 1, r.position.y + 1, r.size.x - 2, 1), Color("3b2f2a"))
	draw_rect(Rect2(r.position.x, r.position.y + 2, r.size.x, r.size.y - 3), Color("3b2f2a"))
	draw_rect(Rect2(r.position.x + 1, r.position.y + r.size.y - 1, r.size.x - 2, 1), Color("3b2f2a"))
	draw_rect(Rect2(r.position.x + 2, r.position.y + 1, r.size.x - 4, 1), shell)
	draw_rect(Rect2(r.position.x + 1, r.position.y + 2, r.size.x - 2, r.size.y - 4), shell)
	draw_rect(Rect2(r.position.x + 2, r.position.y + r.size.y - 2, r.size.x - 4, 1), shell)
	draw_rect(Rect2(r.position.x + 3, r.position.y + 4, 2, 2), Color("e0a03c"))
	draw_rect(Rect2(r.position.x + 6, r.position.y + 7, 2, 1), Color("e0a03c"))


func _layout() -> void:
	var size := Vector2(WindowManager.virtual_size)
	ground_top = size.y - GROUND_HEIGHT
	_handle = Rect2(HANDLE_RECT.position.x, size.y - HANDLE_RECT.size.y - 3, HANDLE_RECT.size.x, HANDLE_RECT.size.y)
	var feet := ground_top + 6.0
	var sky := ground_top - 26.0
	for c: PlaceholderCreature in _creatures:
		c.ground_y = feet
		c.sky_y = sky
		c.set_bounds(20.0, size.x - 4.0)
	_panel.position = Vector2(18, 2)
	_panel.reset_size()
	queue_redraw()


func _spawn_creatures() -> void:
	var specs: Array[Dictionary] = [
		{"name": "Ember (dragon)", "body": Color("d8643c"), "belly": Color("f2c27b"), "size": Vector2i(18, 12), "speed": 9.0, "flyer": false, "x": 120.0},
		{"name": "Brook (kelpie)", "body": Color("3f8fb0"), "belly": Color("a9e0e6"), "size": Vector2i(16, 11), "speed": 6.0, "flyer": false, "x": 400.0},
		{"name": "Gale (griffin)", "body": Color("c9a24a"), "belly": Color("f4e3b0"), "size": Vector2i(14, 9), "speed": 14.0, "flyer": true, "x": 260.0},
	]
	var size := Vector2(WindowManager.virtual_size)
	var i := 0
	for spec: Dictionary in specs:
		var c := PlaceholderCreature.new()
		c.display_name = spec["name"]
		c.body_color = spec["body"]
		c.belly_color = spec["belly"]
		c.body_size = spec["size"]
		c.speed = spec["speed"]
		c.flyer = spec["flyer"]
		add_child(c)
		var ground := size.y - GROUND_HEIGHT
		var start_x: float = spec["x"]
		c.setup(start_x, ground + 6.0, ground - 26.0, 20.0, size.x - 4.0, 1000 + i)
		_creatures.append(c)
		i += 1


func _send_passthrough() -> void:
	var rects: Array[Rect2] = []
	for c: PlaceholderCreature in _creatures:
		rects.append(c.hitbox())
	if _panel.visible:
		rects.append(_panel.get_rect())
	WindowManager.update_passthrough(ground_top, rects, _handle)


func _creature_at(at: Vector2) -> PlaceholderCreature:
	for i: int in range(_creatures.size() - 1, -1, -1):
		if _creatures[i].hitbox().has_point(at):
			return _creatures[i]
	return null


func _mouse_in_window() -> bool:
	var m := get_viewport().get_mouse_position()
	return Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).has_point(m)


## Click-through mode keeps everything visible; only the handle takes clicks.
func _on_strip_mode_changed(click_through: bool) -> void:
	if click_through:
		_panel.visible = false
	queue_redraw()
