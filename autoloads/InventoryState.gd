extends Node
## What you hold (technical design §6): items by id, and the hotbar on the
## focus panel. Food comes from the pond, your starting stock and the
## Peddler (the garden joins in M5); you can't run out of anything that
## matters, since a hungry creature only grows slower (game design §9.1).

signal items_changed(id: StringName, qty: int)

## A new game's pantry.
const STARTING_STOCK: Dictionary[StringName, int] = {
	&"pond_fish": 8,
	&"sunwheat": 8,
	&"ember_pepper": 2,
	&"healing_herb": 1,
}
const HOTBAR_SLOTS: int = 6

var items: Dictionary[StringName, int] = {}
## Item ids on the focus panel's hotbar, left to right (&"" = empty slot).
var hotbar: Array[StringName] = []


func reset() -> void:
	items = STARTING_STOCK.duplicate()
	hotbar.clear()
	for id: StringName in ContentDB.foods:
		_put_on_hotbar(id)
	_pad_hotbar()


func count(id: StringName) -> int:
	return items.get(id, 0)


func add(id: StringName, qty: int = 1) -> void:
	if qty <= 0:
		return
	items[id] = count(id) + qty
	_put_on_hotbar(id)
	items_changed.emit(id, items[id])


## Takes `qty` if you have them. False (and nothing taken) otherwise.
func take(id: StringName, qty: int = 1) -> bool:
	if qty <= 0 or count(id) < qty:
		return false
	items[id] = count(id) - qty
	items_changed.emit(id, items[id])
	return true


## Every item you hold at least one of, in content order.
func held() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in ContentDB.foods:
		if count(id) > 0:
			out.append(id)
	return out


func _put_on_hotbar(id: StringName) -> void:
	if id in hotbar:
		return
	var empty := hotbar.find(&"")
	if empty >= 0:
		hotbar[empty] = id
	elif hotbar.size() < HOTBAR_SLOTS:
		hotbar.append(id)


func _pad_hotbar() -> void:
	while hotbar.size() < HOTBAR_SLOTS:
		hotbar.append(&"")


func to_save() -> Dictionary:
	var out := {}
	for id: StringName in items:
		out[String(id)] = items[id]
	var bar: Array[String] = []
	for id: StringName in hotbar:
		bar.append(String(id))
	return {"items": out, "hotbar": bar}


func from_save(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return  # a save from before the inventory: the starting pantry
	items.clear()
	var saved: Dictionary = d.get("items", {})
	for key: Variant in saved:
		var qty := int(saved[key])
		if qty > 0:
			items[StringName(str(key))] = qty
	hotbar.clear()
	var bar: Array = d.get("hotbar", [])
	for entry: Variant in bar.slice(0, HOTBAR_SLOTS):
		var id := StringName(str(entry))
		hotbar.append(id if ContentDB.get_food(id) != null else &"")
	_pad_hotbar()
	for id: StringName in ContentDB.foods:
		_put_on_hotbar(id)
