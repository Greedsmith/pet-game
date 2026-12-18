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
## Gap between the pond and the focus panel, and the panel's margin.
const PANEL_GAP: float = 3.0
const POND_WIDTH: float = 34.0
const POND_DEPTH: float = 7.0
const PANEL_MARGIN := Vector2(2, 1)
const GRASS := Color("6fae4f")
const GRASS_DARK := Color("4f8a3c")
const SOIL := Color("8a5a3b")
const SOIL_DARK := Color("6d452d")

var ground_top: float = 0.0
## Each habitat segment's left and right x, and the pond (strip coordinates).
var segments: Array[Vector2] = []
var pond: Rect2 = Rect2()
var show_outline: bool = false
var clicks_creature: int = 0
var clicks_ground: int = 0

var _views: Dictionary[String, CreatureView] = {}
var _incubator: IncubatorView
var _fixtures: StripFixtures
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
	_fixtures = StripFixtures.new()
	_fixtures.creature_x = func(id: String) -> float:
		var v: CreatureView = _views.get(id, null)
		return v.position.x if v != null else NAN
	add_child(_fixtures)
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
	CreatureState.moved.connect(_on_moved)
	HabitatState.layout_changed.connect(queue_redraw)
	UpgradeState.upgrade_bought.connect(func(_id: StringName) -> void:
		queue_redraw()
		for view: CreatureView in _views.values():
			_fit_view(view))
	PeddlerState.peddler_arrived.connect(func() -> void: _fixtures.float_text(_fixtures.cart_rect().get_center() - Vector2(0, 8), "The Peddler is here!", Color("ffd257")))
	EggState.egg_hatched.connect(_on_hatched)
	SaveManager.loaded.connect(func(_source: String) -> void: _rebuild_views())
	WindowManager.layout_changed.connect(_layout)
	WindowManager.strip_mode_changed.connect(_on_strip_mode_changed)
	_layout()
	_rebuild_views()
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
	var thing := _fixtures.hit_at(at)
	if thing.get("kind", &"") == &"drop":
		_collect_drop(str(thing["id"]))
		return
	var view := _view_at(at)
	if view == null and not thing.is_empty():
		_on_fixture_click(thing)
		return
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
	# The plain ground (nest, pond), then each habitat in its biome's colours.
	_draw_ground(0.0, width, GRASS, GRASS_DARK, SOIL, SOIL_DARK)
	for i: int in segments.size():
		var biome := HabitatState.get_biome(i)
		if biome != null:
			_draw_ground(segments[i].x, segments[i].y, biome.grass, biome.grass_dark, biome.soil, biome.soil_dark)
			_draw_biome_details(biome.id, segments[i])
		if i > 0 and not UpgradeState.has(&"auto_feeder"):
			_draw_marker(segments[i].x)
	_draw_pond()
	_draw_handle()
	if _drag_item != &"":
		var at := get_local_mouse_position()
		PixelIcons.draw_item(self, _drag_item, at - Vector2(4, 8))
	if show_outline and WindowManager.virtual_polygon.size() >= 2:
		var closed := WindowManager.virtual_polygon.duplicate()
		closed.append(closed[0])
		draw_polyline(closed, Color(1, 0.25, 0.6, 0.9), 1.0)


func _draw_ground(left: float, right: float, grass: Color, grass_dark: Color, soil: Color, soil_dark: Color) -> void:
	var size := Vector2(WindowManager.virtual_size)
	var w := right - left
	draw_rect(Rect2(left, ground_top + 3, w, size.y - ground_top - 3), soil)
	for x: int in range(int(left), int(right), 7):
		draw_rect(Rect2(x + 2, ground_top + 8 + (x % 3) * 4, 2, 1), soil_dark)
	draw_rect(Rect2(left, ground_top, w, 4), grass)
	for x: int in range(int(left), int(right), 5):
		draw_rect(Rect2(x, ground_top - 1 - (x % 2), 1, 1 + (x % 2)), grass_dark)


## Flowers in a meadow; rocks and glowing cracks on a volcano.
func _draw_biome_details(biome_id: StringName, range_x: Vector2) -> void:
	match biome_id:
		&"meadow":
			var petals: Array[Color] = [Color("f4e04a"), Color("f0a0c8"), Color("ffffff")]
			for x: int in range(int(range_x.x) + 6, int(range_x.y) - 4, 23):
				draw_rect(Rect2(x, ground_top - 3, 1, 3), Color("4f8a3c"))
				draw_rect(Rect2(x - 1, ground_top - 4, 3, 1), petals[(x / 23) % petals.size()])
		&"volcano":
			for x: int in range(int(range_x.x) + 9, int(range_x.y) - 6, 31):
				draw_rect(Rect2(x, ground_top - 2, 4, 2), Color("5a4f48"))
				draw_rect(Rect2(x + 1, ground_top - 3, 2, 1), Color("6a5f58"))
			var glow := Color(1.0, 0.45, 0.2, 0.55 + 0.25 * sin(Time.get_ticks_msec() / 900.0))
			for x: int in range(int(range_x.x) + 17, int(range_x.y) - 6, 41):
				draw_rect(Rect2(x, ground_top + 6, 3, 1), glow)
				draw_rect(Rect2(x + 2, ground_top + 7, 2, 1), glow)


## A little stone marker where one habitat ends and the next begins.
func _draw_marker(x: float) -> void:
	draw_rect(Rect2(x - 1, ground_top - 5, 3, 6), Color("3b3330"))
	draw_rect(Rect2(x, ground_top - 4, 1, 4), Color("8a8078"))


func _draw_pond() -> void:
	if pond.size.x <= 0.0:
		return
	var r := pond
	draw_rect(Rect2(r.position.x + 2, r.position.y, r.size.x - 4, r.size.y), Color("3f7fb0"))
	draw_rect(Rect2(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2), Color("3f7fb0"))
	draw_rect(Rect2(r.position.x + 2, r.position.y, r.size.x - 4, 1), Color("8fc8e8"))
	var t := Time.get_ticks_msec() / 1000.0
	for i: int in 3:
		var wx := r.position.x + 4.0 + fmod(t * 2.0 + i * 9.0, r.size.x - 10.0)
		draw_rect(Rect2(roundf(wx), r.position.y + 2 + i * 2, 3, 1), Color("6fa8d8"))
	draw_rect(Rect2(r.position.x + 1, r.position.y - 5, 1, 5), Color("5f8a3c"))
	draw_rect(Rect2(r.position.x + 3, r.position.y - 3, 1, 3), Color("5f8a3c"))
	draw_rect(Rect2(r.end.x - 2, r.position.y - 4, 1, 4), Color("5f8a3c"))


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
	pond = Rect2(_focus.position.x - PANEL_GAP - POND_WIDTH, ground_top + 2.0, POND_WIDTH, POND_DEPTH)
	segments.clear()
	var habitat_right := pond.position.x - 4.0
	var share := (habitat_right - WALK_LEFT) / HabitatState.SEGMENTS
	for i: int in HabitatState.SEGMENTS:
		segments.append(Vector2(roundf(WALK_LEFT + i * share), roundf(WALK_LEFT + (i + 1) * share)))
	_fixtures.ground_top = ground_top
	_fixtures.ground_y = ground_top + 6.0
	_fixtures.pond = pond
	_fixtures.segments = segments
	_fixtures.feeder_x = segments[1].x if segments.size() > 1 else WALK_LEFT + 20.0
	for view: CreatureView in _views.values():
		view.ground_y = ground_top + 6.0
		view.sky_y = ground_top - 26.0
		_fit_view(view)
	_debug_panel.position = Vector2(18, 2)
	_debug_panel.reset_size()
	queue_redraw()


## A creature walks in its own habitat; it bathes in the pond.
func _fit_view(view: CreatureView) -> void:
	var c := CreatureState.get_creature(view.creature_id)
	var segment := clampi(c.segment_index if c != null else 0, 0, segments.size() - 1)
	view.set_bounds(segments[segment].x, segments[segment].y)
	view.pond_x = pond.get_center().x
	view.feeder_x = _fixtures.feeder_x if UpgradeState.has(&"auto_feeder") else NAN
	view.sync()


func _segment_of(id: String) -> Vector2:
	var c := CreatureState.get_creature(id)
	return segments[clampi(c.segment_index if c != null else 0, 0, segments.size() - 1)]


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
	var home := _segment_of(id)
	# Ids are sequential (cr1, cr2...) and so are their plain hashes; an MD5
	# first spreads neighbours across the habitat.
	var start_x := home.x + 10.0 + absi(id.md5_text().hash()) % int(maxf(1.0, home.y - home.x - 20.0))
	view.setup(start_x, ground_top + 6.0, ground_top - 26.0, home.x, home.y, id.hash())
	_fit_view(view)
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
	# Newborns step out of the nest and walk to their habitat.
	_view_of(creature_id, func(v: CreatureView) -> void:
		var home := _segment_of(creature_id)
		v.setup(WALK_LEFT, ground_top + 6.0, ground_top - 26.0, home.x, home.y, creature_id.hash())
		v.react(&"hatch")
		v.float_text("Hi! I'm %s" % v.display_name))


## Between the strip and the hall, or to another habitat.
func _on_moved(id: String) -> void:
	var c := CreatureState.get_creature(id)
	var view: CreatureView = _views.get(id, null)
	if c == null or c.location != Enums.Location.STRIP:
		if view != null:
			view.queue_free()
			_views.erase(id)
		return
	if view == null:
		_add_view(id)
	else:
		_fit_view(view)


func _on_focus_changed(id: String) -> void:
	for view: CreatureView in _views.values():
		view.focused = view.creature_id == id
	if id != _focus.creature_id:
		_focus.show_creature(id)


# =============================================================================
# The focus panel
# =============================================================================

func _collect_drop(id: String) -> void:
	var at := _fixtures.drop_position(id)
	var amount := EconomyState.collect_drop(id)
	if amount > 0:
		_fixtures.float_text(at, "+%d Gleam" % amount, Color("ffd257"))


func _on_fixture_click(thing: Dictionary) -> void:
	match thing["kind"]:
		&"pond":
			var caught := HabitatState.collect_pond()
			_fixtures.float_text(pond.get_center(), "+%d fish" % caught if caught > 0 else "No fish yet")
		&"feeder":
			var moved := HabitatState.fill_feeder()
			var text := "+%d servings" % moved
			if moved == 0:
				text = "Full" if HabitatState.feeder_servings() >= HabitatState.FEEDER_CAPACITY else "No food to add"
			_fixtures.float_text(_fixtures.feeder_rect().get_center(), text)
		&"peddler":
			_toggle_journal("", true)
			_journal.show_peddler()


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
	if ContentDB.get_food(item) == null or InventoryState.count(item) <= 0:
		var best := CreatureState.best_food_for(id)
		item = best if best != &"" else item
	_refused(id, CreatureState.feed(id, item) if item != &"" else &"none")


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
	elif target == "" and _fixtures.hit_at(at).get("kind", &"") == &"feeder":
		var ok := HabitatState.put_in_feeder(item)
		_fixtures.float_text(_fixtures.feeder_rect().get_center(), "+1 serving" if ok else ("Full" if HabitatState.feeder_servings() >= HabitatState.FEEDER_CAPACITY else "Not for the feeder"))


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
	var thing := _fixtures.hit_at(at) if inside and not on_panel and not WindowManager.click_through else {}
	if hovered != null and thing.get("kind", &"") != &"drop":
		thing = {}
	_fixtures.hovered = thing
	var on_handle := inside and _handle.has_point(at)
	if on_handle != _handle_hovered:
		_handle_hovered = on_handle
		queue_redraw()


func _send_passthrough() -> void:
	var rects: Array[Rect2] = [_incubator.hitbox(), _focus.rect()]
	rects.append_array(_fixtures.rects())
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
