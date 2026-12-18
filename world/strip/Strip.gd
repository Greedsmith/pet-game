extends Node2D
## The desktop strip (main scene): the ground band, the incubator, the
## creatures, the care bar, and the Journal book in the bottom-left corner.
##
## Mouse: click a creature to pet it and open its care bar (feed, Journal);
## right-click a creature to open the care bar without petting. Click a ready
## egg to hatch it, the book to open or close the Journal, and the ground to
## close the care bar. In click-through mode only the book takes clicks;
## clicking it switches back. With `-- --debug` (or `--m0-panel`) the
## right mouse button on the ground shows the diagnostics panel, and
## `-- --journal` opens the Journal at start without taking focus (testing).
##
## This is a view: it reads State and calls State methods, never the reverse.

const GROUND_HEIGHT: int = 22
## How often the click polygon is rebuilt; it is only sent when it changed.
const PASSTHROUGH_INTERVAL: float = 0.25
const HANDLE_RECT := Rect2(3, 0, 10, 12)  # y is set from the ground line
const INCUBATOR_X: float = 28.0
## Creatures walk from here to the right edge (clear of the book and nest).
const WALK_LEFT: float = 40.0
## The care bar closes after this long without the pointer on it or its creature.
const CARE_BAR_SECONDS: float = 6.0
const GRASS := Color("6fae4f")
const GRASS_DARK := Color("4f8a3c")
const SOIL := Color("8a5a3b")
const SOIL_DARK := Color("6d452d")

var ground_top: float = 0.0
var show_outline: bool = false
var clicks_creature: int = 0
var clicks_ground: int = 0

var _views: Dictionary[String, CreatureView] = {}
var _incubator: IncubatorView
var _care: CareBar
var _panel: M0Panel
var _journal: JournalWindow
var _handle: Rect2 = HANDLE_RECT
var _handle_hovered: bool = false
var _passthrough_timer: float = 0.0
var _care_idle: float = 0.0
var _debug: bool = false


func _ready() -> void:
	_debug = WindowManager.options.has("debug") or WindowManager.options.has("m0-panel")
	_incubator = IncubatorView.new()
	add_child(_incubator)
	_care = CareBar.new()
	_care.visible = false
	_care.z_index = 10
	add_child(_care)
	_panel = M0Panel.new()
	_panel.strip = self
	_panel.visible = WindowManager.options.has("m0-panel")
	_panel.z_index = 20
	add_child(_panel)
	_journal = JournalWindow.new()
	_journal.name = "Journal"
	add_child(_journal)
	CreatureState.creature_added.connect(_add_view)
	CreatureState.creature_changed.connect(_on_creature_changed)
	CreatureState.stage_changed.connect(_on_stage_changed)
	CreatureState.petted.connect(func(id: String) -> void: _view_of(id, func(v: CreatureView) -> void: v.poke()))
	CreatureState.fed.connect(func(id: String, _food: StringName) -> void: _view_of(id, func(v: CreatureView) -> void: v.react(&"eat")))
	EggState.egg_hatched.connect(_on_hatched)
	SaveManager.loaded.connect(func(_source: String) -> void: _rebuild_views())
	WindowManager.layout_changed.connect(_layout)
	WindowManager.strip_mode_changed.connect(_on_strip_mode_changed)
	_rebuild_views()
	_layout()
	if WindowManager.options.has("journal"):
		_journal.unfocusable = true
		_toggle_journal.call_deferred("", true)


func _process(delta: float) -> void:
	_update_hover()
	if _care.visible:
		var view: CreatureView = _views.get(_care.creature_id, null)
		if view == null:
			_select("")
		else:
			var box := view.hitbox()
			_care.place(Vector2(view.position.x, box.position.y - 3.0), WindowManager.virtual_size.x)
			_care_idle = 0.0 if view.hovered or _care.hovered_index >= 0 else _care_idle + delta
			if _care_idle >= CARE_BAR_SECONDS:
				_select("")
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
	# Wheel and side buttons arrive as button presses too; only clicks count.
	if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
		return
	var at := get_local_mouse_position()
	get_viewport().set_input_as_handled()
	if _handle.has_point(at):
		if WindowManager.click_through:
			WindowManager.set_click_through(false)
		else:
			_toggle_journal("")
		return
	if WindowManager.click_through:
		return
	var button := _care.button_at(at)
	if button >= 0:
		_on_care_button(_care.action(button))
		return
	var view := _view_at(at)
	if view != null:
		clicks_creature += 1
		if mb.button_index == MOUSE_BUTTON_LEFT and not CreatureState.pet(view.creature_id):
			view.poke()  # still a heart, even when it didn't count
		_select(view.creature_id)
		return
	if _incubator.hitbox().has_point(at):
		if _incubator.is_ready_to_hatch():
			EggState.hatch(_incubator.egg_id())
		return
	clicks_ground += 1
	_select("")
	if mb.button_index == MOUSE_BUTTON_RIGHT and _debug:
		_panel.visible = not _panel.visible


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


## The Journal book. Lilac in click-through mode (click it to switch back).
func _draw_handle() -> void:
	var r := _handle
	var edge := Color("3b2f2a")
	var cover := Color("cfc6e8") if WindowManager.click_through else Color("8f4f3a")
	if _handle_hovered:
		cover = cover.lightened(0.2)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y), edge)
	draw_rect(Rect2(r.position.x + 1, r.position.y + 1, r.size.x - 2, r.size.y - 2), cover)
	draw_rect(Rect2(r.position.x + 2, r.position.y + 1, 1, r.size.y - 2), cover.darkened(0.3))
	draw_rect(Rect2(r.position.x + 4, r.position.y + 3, 4, 3), Color("efe3c8"))
	draw_rect(Rect2(r.position.x + 5, r.position.y + 4, 2, 1), Color("e0a03c"))
	draw_rect(Rect2(r.position.x + 1, r.position.y + r.size.y - 2, r.size.x - 2, 1), Color("efe3c8"))


func _layout() -> void:
	var size := Vector2(WindowManager.virtual_size)
	ground_top = size.y - GROUND_HEIGHT
	_handle = Rect2(HANDLE_RECT.position.x, size.y - HANDLE_RECT.size.y - 3, HANDLE_RECT.size.x, HANDLE_RECT.size.y)
	_incubator.position = Vector2(INCUBATOR_X, ground_top + 6.0)
	for view: CreatureView in _views.values():
		view.ground_y = ground_top + 6.0
		view.sky_y = ground_top - 26.0
		view.set_bounds(WALK_LEFT, size.x - 4.0)
	_panel.position = Vector2(18, 2)
	_panel.reset_size()
	queue_redraw()


# =============================================================================
# Creatures
# =============================================================================

func _rebuild_views() -> void:
	for view: CreatureView in _views.values():
		view.queue_free()
	_views.clear()
	_select("")
	for id: String in CreatureState.ids():
		_add_view(id)
	_incubator.sync()


func _add_view(id: String) -> void:
	var c := CreatureState.get_creature(id)
	if c == null or _views.has(id) or c.location != Enums.Location.STRIP:
		return
	var view := CreatureView.new()
	view.creature_id = id
	view.sync()
	add_child(view)
	move_child(view, _care.get_index())
	var size := Vector2(WindowManager.virtual_size)
	var start_x := WALK_LEFT + 30.0 + absi(id.hash() % 200)
	view.setup(start_x, ground_top + 6.0, ground_top - 26.0, WALK_LEFT, size.x - 4.0, id.hash())
	_views[id] = view


func _view_of(id: String, action: Callable) -> void:
	var view: CreatureView = _views.get(id, null)
	if view != null:
		action.call(view)


func _on_creature_changed(id: String) -> void:
	_view_of(id, func(v: CreatureView) -> void: v.sync())
	if _care.visible and _care.creature_id == id:
		_care.sync()


func _on_stage_changed(id: String, _from: int, to: int) -> void:
	_view_of(id, func(v: CreatureView) -> void:
		v.sync()
		v.react(&"grow")
		var stage := Enums.stage_name(to)
		v.float_text("Now %s %s!" % ["an" if stage.left(1) in ["A", "E"] else "a", stage]))


func _on_hatched(_egg_id: String, creature_id: String) -> void:
	_incubator.sync()
	if not _views.has(creature_id):
		_add_view(creature_id)
	_view_of(creature_id, func(v: CreatureView) -> void:
		v.setup(WALK_LEFT, ground_top + 6.0, ground_top - 26.0, WALK_LEFT, WindowManager.virtual_size.x - 4.0, creature_id.hash())
		v.react(&"hatch")
		v.float_text("Hi! I'm %s" % v.display_name))
	_select(creature_id)


func _select(id: String) -> void:
	for view: CreatureView in _views.values():
		view.selected = view.creature_id == id
	_care.creature_id = id
	_care.visible = id != ""
	_care.hovered_index = -1
	_care_idle = 0.0
	if id != "":
		_care.sync()
		_care.queue_redraw()


func _on_care_button(action: StringName) -> void:
	var id := _care.creature_id
	if action == &"journal":
		_toggle_journal(id, true)
		return
	var result := CreatureState.feed(id, action)
	if result == &"full":
		_view_of(id, func(v: CreatureView) -> void:
			v.react(&"refuse")
			v.float_text("Not hungry"))
	_care_idle = 0.0


func _toggle_journal(creature_id: String, keep_open: bool = false) -> void:
	if _journal.visible and not keep_open:
		_journal.hide()
	else:
		_journal.open(WindowManager.ui_scale, creature_id)


# =============================================================================
# Hover and click-through
# =============================================================================

func _update_hover() -> void:
	var inside := WindowManager.is_mouse_inside() or not WindowManager.enabled
	var at := get_local_mouse_position()
	var button := _care.button_at(at) if inside else -1
	_care.hovered_index = button
	var hovered: CreatureView = _view_at(at) if inside and button < 0 else null
	for view: CreatureView in _views.values():
		view.hovered = view == hovered
	_incubator.hovered = inside and hovered == null and button < 0 and _incubator.hitbox().has_point(at)
	var on_handle := inside and _handle.has_point(at)
	if on_handle != _handle_hovered:
		_handle_hovered = on_handle
		queue_redraw()


func _send_passthrough() -> void:
	var rects: Array[Rect2] = [_incubator.hitbox()]
	for view: CreatureView in _views.values():
		rects.append(view.hitbox())
	if _care.visible:
		rects.append(_care.rect())
	if _panel.visible:
		rects.append(_panel.get_rect())
	WindowManager.update_passthrough(ground_top, rects, _handle)


func _view_at(at: Vector2) -> CreatureView:
	var found: CreatureView = null
	for view: CreatureView in _views.values():
		if view.hitbox().has_point(at):
			found = view
	return found


## Click-through mode keeps everything visible; only the book takes clicks.
func _on_strip_mode_changed(click_through: bool) -> void:
	if click_through:
		_panel.visible = false
		_select("")
	queue_redraw()
