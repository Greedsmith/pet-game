class_name JournalWindow
extends Window
## The Keeper's Journal (minimal version until M4): a normal OS window. Shows
## the incubator, every creature (stage, growth, needs, personality, where it
## lives), the pantry and the Peddler; care, hatch, rename, move creatures
## and trade from here too. Closing it only hides it. Hidden, it does
## no work (M0 lesson).
##
## Keyboard: with the Linux helper the Journal never takes keyboard focus, so
## you keep typing wherever you were, even while clicking its buttons. The one
## exception is renaming: while the pointer is over Rename the window accepts
## focus, so that click moves it and you can type at once (GNOME won't move
## focus on request, only on a click). Enter saves, Escape cancels, switching
## away or closing the Journal saves; then the Journal stops accepting focus.
## Without the helper it behaves like any window. Its buttons ignore the
## keyboard either way.

const TITLE: String = "Keeper's Journal"
const BASE_SIZE := Vector2i(400, 380)
const REFRESH_SECONDS: float = 0.5
const INK := Color("3b2f2a")
const PAPER := Color("f6eedb")
const PAPER_DARK := Color("e8dcc0")
const ACCENT := Color("8f4f3a")

var _rows: VBoxContainer
var _scroll: ScrollContainer
var _clock_label: Label
var _save_label: Label
var _egg_box: VBoxContainer
var _creature_box: VBoxContainer
var _shop: JournalShop
var _cards: Dictionary[String, Dictionary] = {}
var _egg_rows: Dictionary[String, Dictionary] = {}
var _refresh_timer: float = 0.0
var _last_save_text: String = "Not saved yet this session"
var _ui_scale: int = 1


func _init() -> void:
	title = TITLE
	visible = false
	wrap_controls = false
	transient = false
	min_size = BASE_SIZE * 3 / 4


func _ready() -> void:
	close_requested.connect(close)
	visibility_changed.connect(_on_visibility_changed)
	# Switching to another window ends a rename (keeping what was typed), so
	# coming back never finds a text field waiting for keys.
	focus_exited.connect(_close_renames)
	theme = _make_theme()
	var background := PanelContainer.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	background.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	var heading := Label.new()
	heading.text = TITLE
	heading.add_theme_font_size_override("font_size", 18)
	heading.add_theme_color_override("font_color", ACCENT)
	column.add_child(heading)
	_clock_label = Label.new()
	_clock_label.add_theme_font_size_override("font_size", 11)
	column.add_child(_clock_label)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 8)
	_scroll.add_child(_rows)
	_rows.add_child(_section_label("Incubator"))
	_egg_box = VBoxContainer.new()
	_rows.add_child(_egg_box)
	_rows.add_child(_section_label("Creatures"))
	_creature_box = VBoxContainer.new()
	_creature_box.add_theme_constant_override("separation", 10)
	_rows.add_child(_creature_box)
	_shop = JournalShop.new()
	_rows.add_child(_shop)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	_save_label = Label.new()
	_save_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_label.add_theme_font_size_override("font_size", 11)
	footer.add_child(_save_label)
	var quit := _button("Quit game", SaveManager.quit_game)
	quit.tooltip_text = "Saves and closes Mytho's Nest. Nothing happens while it's closed."
	footer.add_child(quit)
	SaveManager.saved.connect(func(_p: String) -> void: _last_save_text = "Saved at %s" % Time.get_time_string_from_system().left(5))
	CreatureState.creature_added.connect(func(_id: String) -> void: _rebuild())
	EggState.egg_added.connect(func(_id: String) -> void: _rebuild())
	EggState.egg_hatched.connect(func(_e: String, _c: String) -> void: _rebuild())
	SaveManager.loaded.connect(func(_s: String) -> void: _rebuild())
	_rebuild()
	set_process(false)


## Shows the Journal (sized for the screen's scale), optionally scrolled to a
## creature, and brings it to the front.
func open(ui_scale: int, focus_creature: String = "") -> void:
	_ui_scale = maxi(1, ui_scale)
	content_scale_factor = _ui_scale
	min_size = BASE_SIZE * 3 / 4 * _ui_scale
	if not visible:
		size = BASE_SIZE * _ui_scale
		var usable := DisplayServer.screen_get_usable_rect(DisplayServer.get_primary_screen())
		position = usable.position + (usable.size - size) / 2
		# Godot makes a window that is unfocusable from the start unmanaged (no
		# title bar), so it opens focusable and the helper takes focus away.
		unfocusable = false
		show()
		_keep_keyboard_away()
	elif not WindowManager.set_ui_focus(self, WindowManager.UiFocus.RAISE):
		grab_focus()
	if focus_creature != "" and _cards.has(focus_creature):
		var card: Control = _cards[focus_creature]["card"]
		_scroll.ensure_control_visible.call_deferred(card)


## Scrolls to the pantry and the Peddler's stall.
func show_peddler() -> void:
	_shop.refresh()
	_scroll.ensure_control_visible.call_deferred(_shop)


## Hides the Journal (Godot destroys its OS window until it opens again).
func close() -> void:
	_close_renames()
	unfocusable = false
	hide()


## Keyboard focus stays where you were typing. With the helper, Godot's own
## "focus on click" is switched off too (the runtime unfocusable flag).
func _keep_keyboard_away() -> void:
	if WindowManager.set_ui_focus(self, WindowManager.UiFocus.NONE):
		unfocusable = true


## The next click may focus this window (the pointer is over Rename).
func _accept_keyboard_from_click() -> void:
	if WindowManager.set_ui_focus(self, WindowManager.UiFocus.ALLOW):
		unfocusable = false


func _is_renaming() -> bool:
	for id: String in _cards:
		if (_cards[id]["edit"] as Control).visible:
			return true
	return false


func _on_visibility_changed() -> void:
	set_process(visible)
	if not visible:
		_close_renames()
	WindowManager.set_ui_window_open(visible)
	if visible:
		_refresh()


func _process(delta: float) -> void:
	_refresh_timer += delta
	if _refresh_timer >= REFRESH_SECONDS:
		_refresh_timer = 0.0
		_refresh()


# =============================================================================
# Building
# =============================================================================

func _rebuild() -> void:
	if _egg_box == null:
		return
	for child: Node in _egg_box.get_children():
		child.queue_free()
	for child: Node in _creature_box.get_children():
		child.queue_free()
	_egg_rows.clear()
	_cards.clear()
	for id: String in EggState.ids():
		_add_egg_row(id)
	if EggState.eggs.is_empty():
		_egg_box.add_child(_muted_label("The incubator is empty."))
	for id: String in CreatureState.ids():
		_add_card(id)
	if CreatureState.creatures.is_empty():
		_creature_box.add_child(_muted_label("No creatures yet. Your egg will hatch soon."))
	_refresh()


func _add_egg_row(id: String) -> void:
	var egg := EggState.get_egg(id)
	var species := ContentDB.get_species(egg.species_id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label := Label.new()
	name_label.text = "%s egg" % (species.display_name if species != null else "Mystery")
	name_label.custom_minimum_size.x = 140
	row.add_child(name_label)
	var bar := _bar(Color("f0a040"))
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bar)
	var status := Label.new()
	status.custom_minimum_size.x = 110
	row.add_child(status)
	var hatch := _button("Hatch", func() -> void: EggState.hatch(id))
	row.add_child(hatch)
	_egg_box.add_child(row)
	_egg_rows[id] = {"bar": bar, "status": status, "hatch": hatch}


func _add_card(id: String) -> void:
	var c := CreatureState.get_creature(id)
	var species := ContentDB.get_species(c.species_id)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER_DARK
	style.set_corner_radius_all(3)
	style.set_content_margin_all(6)
	card.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	card.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	top.add_theme_constant_override("separation", 6)
	var name_label := Label.new()
	name_label.text = c.name
	name_label.add_theme_font_size_override("font_size", 16)
	top.add_child(name_label)
	var rename := _button("Rename", func() -> void: _start_rename(id))
	rename.mouse_entered.connect(_accept_keyboard_from_click)
	rename.mouse_exited.connect(func() -> void:
		if not _is_renaming():
			_keep_keyboard_away())
	top.add_child(rename)
	var name_edit := LineEdit.new()
	name_edit.visible = false
	name_edit.max_length = CreatureState.MAX_NAME_LENGTH
	name_edit.custom_minimum_size.x = 150
	name_edit.text_submitted.connect(func(_text: String) -> void: _finish_rename(id, true))
	name_edit.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"):
			name_edit.accept_event()
			_finish_rename(id, false))
	top.add_child(name_edit)
	var save := _button("Save", func() -> void: _finish_rename(id, true))
	save.visible = false
	top.add_child(save)
	var cancel := _button("Cancel", func() -> void: _finish_rename(id, false))
	cancel.visible = false
	top.add_child(cancel)
	var kind := Label.new()
	kind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kind.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	kind.custom_minimum_size.x = 60
	top.add_child(kind)
	var stage_bar := _bar(Color("7fae5a"))
	column.add_child(stage_bar)
	var growth := Label.new()
	growth.add_theme_font_size_override("font_size", 11)
	growth.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(growth)
	var needs := GridContainer.new()
	needs.columns = 3
	needs.add_theme_constant_override("h_separation", 8)
	column.add_child(needs)
	var bars: Dictionary[StringName, Array] = {}
	var colors: Dictionary[StringName, Color] = {&"hunger": Color("e0903c"), &"happiness": Color("ff6b8a"), &"energy": Color("e0b030"), &"cleanliness": Color("5fa3d0"), &"health": Color("d05050")}
	for need: StringName in Needs.ACTIVE:
		var label := Label.new()
		label.text = String(need).capitalize()
		label.custom_minimum_size.x = 80
		needs.add_child(label)
		var bar := _bar(colors.get(need, ACCENT))
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		needs.add_child(bar)
		var value := Label.new()
		value.custom_minimum_size.x = 30
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		needs.add_child(value)
		bars[need] = [bar, value]
	var about := Label.new()
	about.add_theme_font_size_override("font_size", 11)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var personality: Array[String] = []
	for t: StringName in c.traits:
		personality.append("%s (%s)" % [Traits.display_name(t), Traits.DESCRIPTIONS.get(t, "").trim_suffix(".").to_lower()])
	about.text = "%s. From %s myth. Hatched %s." % [" and ".join(personality) if not personality.is_empty() else "No traits", species.origin_label if species != null else "unknown", Time.get_date_string_from_unix_time(int(c.hatched_at_unix))]
	column.add_child(about)
	var place := HFlowContainer.new()
	place.add_theme_constant_override("h_separation", 6)
	place.add_theme_constant_override("v_separation", 4)
	column.add_child(place)
	var place_label := Label.new()
	place_label.add_theme_font_size_override("font_size", 11)
	place_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	place.add_child(place_label)
	var move := _button("Move", func() -> void: CreatureState.move_to_segment(id, 1 - CreatureState.get_creature(id).segment_index))
	place.add_child(move)
	var hall := _button("Send to hall", func() -> void:
		var here := CreatureState.get_creature(id)
		if here.location == Enums.Location.HALL:
			CreatureState.bring_to_strip(id)
		else:
			CreatureState.send_to_hall(id))
	hall.tooltip_text = "The hall holds creatures in rest: nothing drains, nothing grows. The strip holds %d." % HabitatState.CAPACITY
	place.add_child(hall)
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", 6)
	buttons.add_theme_constant_override("v_separation", 4)
	column.add_child(buttons)
	var feeds: Dictionary[StringName, Button] = {}
	for food: FoodData in ContentDB.foods.values():
		var food_id := food.id
		var verb := "Give" if food.category == &"medicine" else "Feed"
		var feed := _button("%s %s" % [verb, food.display_name.to_lower()], func() -> void: _feed(id, food_id))
		feed.tooltip_text = food.description
		buttons.add_child(feed)
		feeds[food_id] = feed
	buttons.add_child(_button("Pet", func() -> void: CreatureState.pet(id)))
	buttons.add_child(_button("Play", func() -> void: _care(id, CreatureState.play(id))))
	buttons.add_child(_button("Clean", func() -> void: _care(id, CreatureState.clean(id))))
	var note := Label.new()
	note.add_theme_font_size_override("font_size", 11)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(note)
	_creature_box.add_child(card)
	_cards[id] = {"card": card, "name": name_label, "rename": rename, "edit": name_edit, "save": save, "cancel": cancel, "kind": kind, "stage_bar": stage_bar, "growth": growth, "needs": bars, "note": note, "place": place_label, "move": move, "hall": hall, "feeds": feeds}


# =============================================================================
# Refreshing
# =============================================================================

func _refresh() -> void:
	if _clock_label == null or not visible:
		return
	var speed_text := "" if is_equal_approx(SimClock.speed, 1.0) else " · speed %s×" % String.num(SimClock.speed, 2)
	_clock_label.text = "Time played: %s%s" % [TimeText.duration(SimClock.sim_seconds), speed_text]
	var loaded := SaveManager.loaded_from
	var from_backup := " · loaded from backup %s" % loaded if loaded.begins_with("save.bak") else ""
	_save_label.text = "%s · autosaves every minute%s" % [_last_save_text, from_backup]
	for id: String in _egg_rows:
		var egg := EggState.get_egg(id)
		if egg == null:
			continue
		var row: Dictionary = _egg_rows[id]
		(row["bar"] as ProgressBar).value = egg.progress_hours / egg.needed_hours * 100.0
		var ready := egg.state == Enums.EggState.READY
		(row["hatch"] as Button).disabled = not ready
		var real_seconds := EggState.hours_left(id) * 3600.0 / maxf(SimClock.speed * EggState.incubation_rate(), 0.001)
		if egg.state == Enums.EggState.STORED:
			(row["status"] as Label).text = "Waiting its turn"
		else:
			(row["status"] as Label).text = "Ready to hatch!" if ready else "%s left" % TimeText.duration(real_seconds)
	for id: String in _cards:
		_refresh_card(id)
	_shop.refresh()


func _refresh_card(id: String) -> void:
	var c := CreatureState.get_creature(id)
	if c == null:
		return
	var card: Dictionary = _cards[id]
	var species := ContentDB.get_species(c.species_id)
	(card["kind"] as Label).text = "%s · %s · %s" % [species.display_name if species != null else "?", Enums.stage_name(c.stage), Enums.activity_name(c.activity)]
	(card["name"] as Label).text = c.name
	var rarity := species.rarity if species != null else Enums.Rarity.UNCOMMON
	var needed := Growth.stage_hours(c.stage, rarity)
	var stage_bar: ProgressBar = card["stage_bar"]
	var rate := CreatureState.growth_rate_of(id)
	var growth_label: Label = card["growth"]
	if is_inf(needed):
		stage_bar.value = 100.0
		growth_label.text = "Fully grown. Growth ×%.2f." % rate
	else:
		stage_bar.value = c.growth / needed * 100.0
		var left := CreatureState.growth_hours_left(id)
		var real_seconds := left * 3600.0 / maxf(rate * SimClock.speed, 0.001)
		var next := Enums.stage_name(Growth.next_stage(c.stage))
		var starving := " Starving: growth is halved." if c.needs.get(&"hunger", 1.0) <= 0.0 else ""
		if c.sick:
			starving += " Sick: growth is halved until it's well (food, cleaning, rest, a healing herb)."
		growth_label.text = "Becomes %s %s in about %s of play at this rate (growth ×%.2f).%s" % [_article(next), next, TimeText.duration(real_seconds), rate, starving]
	var biome := HabitatState.get_biome(c.segment_index)
	var other := HabitatState.get_biome(1 - c.segment_index)
	var in_hall := c.location == Enums.Location.HALL
	if in_hall:
		(card["place"] as Label).text = "Resting in the hall."
	else:
		(card["place"] as Label).text = "Lives in the %s%s." % [biome.display_name if biome != null else "?", " (feels at home)" if CreatureState.feels_at_home(id) else ""]
	var move: Button = card["move"]
	move.text = "Move to the %s" % (other.display_name if other != null else "?")
	move.visible = not in_hall
	var hall: Button = card["hall"]
	hall.text = "Bring to the strip" if in_hall else "Send to hall"
	hall.disabled = in_hall and CreatureState.strip_count() >= HabitatState.CAPACITY
	var feeds: Dictionary[StringName, Button] = card["feeds"]
	for food_id: StringName in feeds:
		var food := ContentDB.get_food(food_id)
		var verb := "Give" if food.category == &"medicine" else "Feed"
		feeds[food_id].text = "%s %s (%d)" % [verb, food.display_name.to_lower(), InventoryState.count(food_id)]
		feeds[food_id].disabled = InventoryState.count(food_id) <= 0 or in_hall
	var bars: Dictionary[StringName, Array] = card["needs"]
	for need: StringName in bars:
		var value: float = c.needs.get(need, 0.0)
		(bars[need][0] as ProgressBar).value = value
		(bars[need][1] as Label).text = "%d" % roundi(value)


func _feed(id: String, food_id: StringName) -> void:
	_care(id, CreatureState.feed(id, food_id))


## Shows why care was turned down ("Too tired"), or clears the note.
func _care(id: String, result: StringName) -> void:
	var note: Label = _cards[id]["note"] if _cards.has(id) else null
	if note != null:
		var text := CareText.refusal(result)
		note.text = text + "." if text != "" else ""


## Shows the name field (and Save/Cancel) in place of the name.
func _start_rename(id: String) -> void:
	var c := CreatureState.get_creature(id)
	if c == null or not _cards.has(id):
		return
	var card: Dictionary = _cards[id]
	_set_renaming(card, true)
	var edit: LineEdit = card["edit"]
	edit.text = c.name
	# Typing needs the keyboard. The click on Rename normally brought it (see
	# _accept_keyboard_from_click); asking as well covers other window
	# managers, and the window keeps accepting clicks while the field is open.
	unfocusable = false
	if not WindowManager.set_ui_focus(self, WindowManager.UiFocus.TAKE):
		grab_focus()
	edit.grab_focus()
	edit.edit()
	edit.select_all()


## Saves (an empty name keeps the old one) or cancels, then hides the field.
func _finish_rename(id: String, keep: bool) -> void:
	if not _cards.has(id):
		return
	var card: Dictionary = _cards[id]
	var edit: LineEdit = card["edit"]
	if not edit.visible:
		return
	if keep:
		CreatureState.rename(id, edit.text)
	edit.unedit()
	edit.release_focus()
	_set_renaming(card, false)
	_refresh_card(id)
	if visible:
		_keep_keyboard_away()


func _close_renames() -> void:
	for id: String in _cards:
		_finish_rename(id, true)


func _set_renaming(card: Dictionary, on: bool) -> void:
	(card["name"] as Control).visible = not on
	(card["rename"] as Control).visible = not on
	(card["edit"] as Control).visible = on
	(card["save"] as Control).visible = on
	(card["cancel"] as Control).visible = on


# =============================================================================
# Helpers
# =============================================================================

## A button that only reacts to the mouse (keyboard focus stays where it was).
func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b


func _section_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", ACCENT)
	return label


func _muted_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", INK.lightened(0.35))
	return label


func _bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


static func _article(word: String) -> String:
	return "an" if word.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a"


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 13
	var panel := StyleBoxFlat.new()
	panel.bg_color = PAPER
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_color("font_color", "Label", INK)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.12)
	track.set_corner_radius_all(2)
	t.set_stylebox("background", "ProgressBar", track)
	var button := StyleBoxFlat.new()
	button.bg_color = Color("efe3c8")
	button.border_color = INK.lightened(0.3)
	button.set_border_width_all(1)
	button.set_corner_radius_all(3)
	button.set_content_margin_all(4)
	var button_hover := button.duplicate() as StyleBoxFlat
	button_hover.bg_color = Color("f6dfa8")
	var button_off := button.duplicate() as StyleBoxFlat
	button_off.bg_color = PAPER_DARK
	button_off.border_color = INK.lightened(0.6)
	t.set_stylebox("normal", "Button", button)
	t.set_stylebox("hover", "Button", button_hover)
	t.set_stylebox("pressed", "Button", button_hover)
	t.set_stylebox("disabled", "Button", button_off)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", INK.lightened(0.5))
	var edit := StyleBoxFlat.new()
	edit.bg_color = Color("fffaf0")
	edit.border_color = INK.lightened(0.4)
	edit.set_border_width_all(1)
	edit.set_corner_radius_all(2)
	edit.set_content_margin_all(3)
	t.set_stylebox("normal", "LineEdit", edit)
	var edit_focus := edit.duplicate() as StyleBoxFlat
	edit_focus.border_color = ACCENT
	t.set_stylebox("focus", "LineEdit", edit_focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("selection_color", "LineEdit", Color(0.56, 0.31, 0.23, 0.3))
	return t
