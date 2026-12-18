class_name JournalShop
extends VBoxContainer
## The Journal's pantry, upgrades and the Peddler's stall: your Gleam and
## items, the pond and feeder, upgrades to buy, and (while the Peddler
## visits) things to buy and sell.
## Rebuilt when stock or items change; `refresh()` updates the live texts.

const INK := Color("3b2f2a")
const ACCENT := Color("8f4f3a")

var _wallet: Label
var _items_box: HFlowContainer
var _actions: HFlowContainer
var _upgrade_box: VBoxContainer
var _peddler_title: Label
var _peddler_note: Label
var _stock_box: VBoxContainer
var _pond_button: Button
var _feeder_button: Button
var _gleam_button: Button
var _dirty: bool = true


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	add_child(_section_label("Pantry"))
	_wallet = Label.new()
	_wallet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_wallet)
	_items_box = HFlowContainer.new()
	_items_box.add_theme_constant_override("h_separation", 10)
	add_child(_items_box)
	_actions = HFlowContainer.new()
	_actions.add_theme_constant_override("h_separation", 6)
	_actions.add_theme_constant_override("v_separation", 4)
	add_child(_actions)
	_pond_button = _button("Collect fish", func() -> void: HabitatState.collect_pond())
	_actions.add_child(_pond_button)
	_feeder_button = _button("Fill the feeder", func() -> void: HabitatState.fill_feeder())
	_feeder_button.tooltip_text = "Moves food from the pantry into the feeder (staples first)."
	_actions.add_child(_feeder_button)
	_gleam_button = _button("Pick up Gleam", func() -> void: EconomyState.collect_all())
	_actions.add_child(_gleam_button)
	add_child(_section_label("Upgrades"))
	_upgrade_box = VBoxContainer.new()
	add_child(_upgrade_box)
	_peddler_title = _section_label("The Peddler")
	add_child(_peddler_title)
	_peddler_note = _muted_label("")
	add_child(_peddler_note)
	_stock_box = VBoxContainer.new()
	add_child(_stock_box)
	# Methods, not lambdas: Godot drops these connections when the Journal goes.
	InventoryState.items_changed.connect(_mark_dirty.unbind(2))
	PeddlerState.stock_changed.connect(_mark_dirty)
	UpgradeState.upgrade_bought.connect(_mark_dirty.unbind(1))
	SaveManager.loaded.connect(_mark_dirty.unbind(1))


func _mark_dirty() -> void:
	_dirty = true


func refresh() -> void:
	if _dirty:
		_dirty = false
		_rebuild()
	var drops := EconomyState.drops.size()
	_wallet.text = "Gleam: %d%s" % [EconomyState.gleam, "  ·  %d on the ground" % drops if drops > 0 else ""]
	_pond_button.text = "Collect fish (%d)" % HabitatState.pond_fish
	_pond_button.disabled = HabitatState.pond_fish == 0
	_feeder_button.visible = UpgradeState.has(&"auto_feeder")
	_feeder_button.text = "Fill the feeder (%d/%d)" % [HabitatState.feeder_servings(), HabitatState.FEEDER_CAPACITY]
	_feeder_button.disabled = HabitatState.feeder_servings() >= HabitatState.FEEDER_CAPACITY
	_gleam_button.disabled = drops == 0
	if PeddlerState.is_here():
		_peddler_note.text = "Here for another %s. Buys your surplus at half price." % TimeText.duration((PeddlerState.here_until - SimClock.sim_seconds) / maxf(SimClock.speed, 0.001))
	else:
		_peddler_note.text = "Next visit in about %s of play." % TimeText.duration(PeddlerState.seconds_until_visit() / maxf(SimClock.speed, 0.001))
	for row: Node in _upgrade_box.get_children() + _stock_box.get_children():
		var button := row.get_node_or_null("Buy") as Button
		if button != null:
			button.disabled = EconomyState.gleam < int(button.get_meta("price", 0)) or int(button.get_meta("qty", 0)) <= 0


func _rebuild() -> void:
	for child: Node in _items_box.get_children():
		child.queue_free()
	for child: Node in _stock_box.get_children():
		child.queue_free()
	for child: Node in _upgrade_box.get_children():
		child.queue_free()
	for id: StringName in UpgradeState.UPGRADES:
		var row := HBoxContainer.new()
		var what := Label.new()
		what.text = "%s: %s" % [UpgradeState.display_name(id), str(UpgradeState.UPGRADES[id]["description"])]
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.custom_minimum_size.x = 150
		row.add_child(what)
		if UpgradeState.has(id):
			row.add_child(_muted_label("Owned"))
		else:
			var upgrade := id
			var buy := _button("Buy · %d Gleam" % UpgradeState.price(id), func() -> void: UpgradeState.buy(upgrade))
			buy.name = "Buy"
			buy.set_meta("price", UpgradeState.price(id))
			buy.set_meta("qty", 1)
			row.add_child(buy)
		_upgrade_box.add_child(row)
	var any := false
	for id: StringName in ContentDB.foods:
		var qty := InventoryState.count(id)
		if qty <= 0:
			continue
		any = true
		var food := ContentDB.get_food(id)
		var entry := HBoxContainer.new()
		var label := Label.new()
		label.text = "%s ×%d" % [food.display_name, qty]
		label.tooltip_text = food.description
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		entry.add_child(label)
		var price := PeddlerState.sell_price(id)
		if PeddlerState.is_here() and price > 0:
			var sell := _button("Sell (+%d)" % price, func() -> void: PeddlerState.sell(id))
			entry.add_child(sell)
		_items_box.add_child(entry)
	if not any:
		_items_box.add_child(_muted_label("Nothing left. The pond catches fish on its own."))
	if not PeddlerState.is_here():
		return
	for i: int in PeddlerState.stock.size():
		var line := PeddlerState.stock[i]
		var row := HBoxContainer.new()
		var what := Label.new()
		what.text = _line_name(line)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.custom_minimum_size.x = 150
		row.add_child(what)
		var left := Label.new()
		left.text = "%d left" % int(line["qty"]) if line["kind"] == "item" else ("Sold" if int(line["qty"]) <= 0 else "")
		row.add_child(left)
		var index := i
		var buy := _button("Buy · %d Gleam" % int(line["price"]), func() -> void: PeddlerState.buy(index))
		buy.name = "Buy"
		buy.set_meta("price", int(line["price"]))
		buy.set_meta("qty", int(line["qty"]))
		row.add_child(buy)
		_stock_box.add_child(row)


static func _line_name(line: Dictionary) -> String:
	var id := StringName(str(line["id"]))
	match str(line["kind"]):
		"item":
			var food := ContentDB.get_food(id)
			return food.display_name if food != null else String(id)
		"egg":
			var species := ContentDB.get_species(id)
			return "%s egg" % (species.display_name if species != null else "Mystery")
	return String(id)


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
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", INK.lightened(0.35))
	return label
