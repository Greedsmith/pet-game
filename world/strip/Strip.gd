extends Node2D
## The desktop strip (main scene): the ground band, the incubator, the
## creatures with their name tags, the focus panel at the right end (game
## design §3.2), and the Journal book in the bottom-left corner.
##
## Mouse: click a creature to pet it and look after it in the focus panel;
## right-click to look after it without petting. On the panel: the rune
## buttons care for that creature, a hotbar slot picks the food that Feed
## uses (or drag it onto any creature), and clicking the screen pets it (or
## hatches the egg). Click a ready egg in the nest to hatch it, and the book
## to open or close the Journal. In click-through mode only the book takes
## clicks; clicking it switches back. With `-- --debug` (or `--m0-panel`)
## the right mouse button on the ground shows the diagnostics panel, and
## `-- --journal` opens the Journal at start (testing).
##
## This is a view: it reads State and calls State methods, never the reverse.

const GROUND_HEIGHT: int = 22
## How often the click polygon is rebuilt; it is only sent when it changed.
const PASSTHROUGH_INTERVAL: float = 0.25
const HANDLE_RECT := Rect2(3, 0, 10, 12)  # y is set from the ground line
const INCUBATOR_X: float = 28.0
## Creatures walk from here to the focus panel (clear of the book and nest).
const WALK_LEFT: float = 40.0
## Gap between the walking area and the focus panel, and the panel's margin.
const PANEL_GAP: float = 3.0
const PANEL_MARGIN := Vector2(2, 1)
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
var _focus: FocusPanel
var _debug_panel: M0Panel
var _journal: JournalWindow
var _handle: Rect2 = HANDLE_RECT
var _handle_hovered: bool = false
var _passthrough_timer: float = 0.0
var _debug: bool = false
## An item being dragged from the hotbar (&"" when not dragging).
var _drag_item: StringName = &""
var _tags_on_hover: bool = false


func _ready() -> void:
	_debug = WindowManager.options.has("debug") or WindowManager.options.has("m0-panel")
	_tags_on_hover = WindowManager.options.get("name-tags", "") == "hover"
	_incubator = IncubatorView.new()
	add_child(_incubator)
	_focus = FocusPanel.new()
	_focus.z_index = 10
	add_child(_focus)
	_debug_panel = M0Panel.new()
	_debug_panel.strip = self
	_debug_panel.visible = WindowManager.options.has("m0-panel")
	_debug_panel.z_index = 20
	add_child(_debug_panel)
	_journal = JournalWindow.new()
	_journal.name = "Journal"
	add_child(_journal)
	CreatureState.creature_added.connect(_add_view)
	CreatureState.creature_changed.connect(_on_creature_changed)
	CreatureState.stage_changed.connect(_on_stage_changed)
	CreatureState.focus_changed.connect(_on_focus_changed)
	CreatureState.petted.connect(func(id: String) -> void: _react(id, &"pet"))
	CreatureState.fed.connect(func(id: String, _food: StringName) -> void: _react(id, &"eat"))
	CreatureState.played.connect(func(id: String) -> void: _react(id, &"play"))
	CreatureState.cleaned.connect(func(id: String) -> void: _react(id, &"clean"))
	CreatureState.activity_changed.connect(func(id: String, _a: int) -> void: _on_creature_changed(id))
	EggState.egg_hatched.connect(_on_hatched)
	SaveManager.loaded.connect(func(_source: String) -> void: _rebuild_views())
	WindowManager.layout_changed.connect(_layout)
	WindowManager.strip_mode_changed.connect(_on_strip_mode_changed)
	_rebuild_views()
	_layout()
	if WindowManager.options.has("journal"):
		_toggle_journal.call_deferred("", true)


func _process(delta: float) -> void:
	_update_hover()
	if _drag_item != &"":
		queue_redraw()
	_passthrough_timer += delta
	if _passthrough_timer >= PASSTHROUGH_INTERVAL:
		_passthrough_timer = 0.0
		_send_passthrough()
	if show_outline:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	# Wheel and side buttons arrive as button presses too; only clicks count.
	if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
		return
	var at := get_local_mouse_position()
	if not mb.pressed:
		if mb.button_index == MOUSE_BUTTON_LEFT and _drag_item != &"":
			_drop_item(at)
		return
	get_viewport().set_input_as_handled()
	if _handle.has_point(at):
		if WindowManager.click_through:
			WindowManager.set_click_through(false)
		else:
			_toggle_journal("")
		return
	if WindowManager.click_through:
		return
	var hit := _focus.action_at(at)
	if not hit.is_empty():
		_on_panel_click(hit, mb.button_index)
		return
	var view := _view_at(at)
	if view != null:
		clicks_creature += 1
		if mb.button_index == MOUSE_BUTTON_LEFT and not CreatureState.pet(view.creature_id):
			view.poke()  # still a heart, even when it didn't count
		CreatureState.focus(view.creature_id)
		return
	if _incubator.hitbox().has_point(at):
		if _incubator.is_ready_to_hatch():
			EggState.hatch(_incubator.egg_id())
		return
	clicks_ground += 1
	if mb.button_index == MOUSE_BUTTON_RIGHT and _debug:
		_debug_panel.visible = not _debug_panel.visible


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
	if _drag_item != &"":
		var at := get_local_mouse_position()
		PixelIcons.draw_item(self, _drag_item, at - Vector2(4, 8))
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
	_focus.position = Vector2(size.x - FocusPanel.SIZE.x - PANEL_MARGIN.x, size.y - FocusPanel.SIZE.y - PANEL_MARGIN.y).round()
	for view: CreatureView in _views.values():
		view.ground_y = ground_top + 6.0
		view.sky_y = ground_top - 26.0
		view.set_bounds(WALK_LEFT, _walk_right())
	_debug_panel.position = Vector2(18, 2)
	_debug_panel.reset_size()
	queue_redraw()


## The walking area ends just before the focus panel.
func _walk_right() -> float:
	return _focus.position.x - PANEL_GAP


# =============================================================================
# Creatures
# =============================================================================

func _rebuild_views() -> void:
	for view: CreatureView in _views.values():
		view.queue_free()
	_views.clear()
	for id: String in CreatureState.ids():
		_add_view(id)
	_incubator.sync()
	_on_focus_changed(CreatureState.focus_id)


func _add_view(id: String) -> void:
	var c := CreatureState.get_creature(id)
	if c == null or _views.has(id) or c.location != Enums.Location.STRIP:
		return
	var view := CreatureView.new()
	view.creature_id = id
	view.tag_mode = PlaceholderCreature.TagMode.HOVER if _tags_on_hover else PlaceholderCreature.TagMode.ALWAYS
	view.focused = id == CreatureState.focus_id
	view.sync()
	add_child(view)
	move_child(view, _focus.get_index())
	var start_x := WALK_LEFT + 30.0 + absi(id.hash() % 200)
	view.setup(start_x, ground_top + 6.0, ground_top - 26.0, WALK_LEFT, _walk_right(), id.hash())
	_views[id] = view


func _view_of(id: String, action: Callable) -> void:
	var view: CreatureView = _views.get(id, null)
	if view != null:
		action.call(view)


func _on_creature_changed(id: String) -> void:
	_view_of(id, func(v: CreatureView) -> void: v.sync())
	if id == _focus.creature_id:
		_focus.sync()


## A heart (&"pet") or a hop with crumbs (&"eat"), on the strip and the panel.
func _react(id: String, kind: StringName) -> void:
	_view_of(id, func(v: CreatureView) -> void:
		if kind == &"pet":
			v.poke()
		else:
			v.react(kind))
	_focus.react(id, kind)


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
		v.setup(WALK_LEFT, ground_top + 6.0, ground_top - 26.0, WALK_LEFT, _walk_right(), creature_id.hash())
		v.react(&"hatch")
		v.float_text("Hi! I'm %s" % v.display_name))


func _on_focus_changed(id: String) -> void:
	for view: CreatureView in _views.values():
		view.focused = view.creature_id == id
	if id != _focus.creature_id:
		_focus.show_creature(id)


# =============================================================================
# The focus panel
# =============================================================================

func _on_panel_click(hit: Dictionary, button: MouseButton) -> void:
	var id := _focus.creature_id
	match hit["kind"]:
		&"button":
			if button == MOUSE_BUTTON_LEFT and _focus.is_enabled(hit["action"]):
				_do_action(id, hit["action"])
		&"slot":
			var index: int = hit["index"]
			var item := _focus.hotbar_items()[index]
			if item != &"":
				_focus.selected_slot = index
				if button == MOUSE_BUTTON_LEFT:
					_drag_item = item
		&"screen":
			if id != "":
				if button == MOUSE_BUTTON_LEFT and not CreatureState.pet(id):
					_react(id, &"pet")
			elif _incubator.is_ready_to_hatch():
				EggState.hatch(_incubator.egg_id())


func _do_action(id: String, action: StringName) -> void:
	match action:
		&"info":
			_toggle_journal(id, true)
		&"pet":
			if not CreatureState.pet(id):
				_react(id, &"pet")  # still a heart, even when it didn't count
		&"feed":
			_feed(id, _focus.selected_item())
		&"play":
			_refused(id, CreatureState.play(id))
		&"clean":
			_refused(id, CreatureState.clean(id))


func _feed(id: String, item: StringName) -> void:
	if ContentDB.get_food(item) == null:
		item = CreatureState.best_food_for(id)
	_refused(id, CreatureState.feed(id, item))


## A head shake and why ("Too tired"), when care was turned down.
func _refused(id: String, result: StringName) -> void:
	var text := CareText.refusal(result)
	if text == "":
		return
	_view_of(id, func(v: CreatureView) -> void:
		v.react(&"refuse")
		v.float_text(text))
	_focus.react(id, &"refuse")


## Releasing a dragged hotbar item: on a creature (strip or panel screen), it
## feeds that creature.
func _drop_item(at: Vector2) -> void:
	var item := _drag_item
	_drag_item = &""
	queue_redraw()
	var target := ""
	var view := _view_at(at)
	if view != null:
		target = view.creature_id
	elif _focus.action_at(at).get("kind", &"") == &"screen":
		target = _focus.creature_id
	if target != "" and ContentDB.get_food(item) != null:
		_feed(target, item)


func _toggle_journal(creature_id: String, keep_open: bool = false) -> void:
	if _journal.visible and not keep_open:
		_journal.close()
	else:
		_journal.open(WindowManager.ui_scale, creature_id)


# =============================================================================
# Hover and click-through
# =============================================================================

func _update_hover() -> void:
	var inside := WindowManager.is_mouse_inside() or not WindowManager.enabled
	var at := get_local_mouse_position()
	_focus.hover(at, inside)
	var on_panel := inside and _focus.rect().has_point(at)
	var hovered: CreatureView = _view_at(at) if inside and not on_panel else null
	for view: CreatureView in _views.values():
		view.hovered = view == hovered
	_incubator.hovered = inside and hovered == null and not on_panel and _incubator.hitbox().has_point(at)
	var on_handle := inside and _handle.has_point(at)
	if on_handle != _handle_hovered:
		_handle_hovered = on_handle
		queue_redraw()


func _send_passthrough() -> void:
	var rects: Array[Rect2] = [_incubator.hitbox(), _focus.rect()]
	for view: CreatureView in _views.values():
		rects.append(view.hitbox())
	if _debug_panel.visible:
		rects.append(_debug_panel.get_rect())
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
		_debug_panel.visible = false
		_drag_item = &""
	queue_redraw()
