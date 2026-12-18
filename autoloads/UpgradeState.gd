extends Node
## Upgrades you've bought (technical design §6), any time, in the Journal.
## M2 has the auto-feeder; capacity, incubators and the rest arrive in M6.

signal upgrade_bought(id: StringName)

## id → {name, price (Gleam), description}.
const UPGRADES: Dictionary[StringName, Dictionary] = {
	&"auto_feeder": {
		"name": "Auto-feeder",
		"price": 40,
		"description": "A trough between the habitats. Fill it, and hungry creatures eat from it on their own.",
	},
}

var bought: Dictionary[StringName, bool] = {}


func reset() -> void:
	bought.clear()


func has(id: StringName) -> bool:
	return bought.get(id, false)


func price(id: StringName) -> int:
	return int(UPGRADES[id]["price"]) if UPGRADES.has(id) else 0


func display_name(id: StringName) -> String:
	return str(UPGRADES[id]["name"]) if UPGRADES.has(id) else String(id)


## Buys an upgrade with Gleam: ok / owned / poor / unknown.
func buy(id: StringName) -> StringName:
	if not UPGRADES.has(id):
		return &"unknown"
	if has(id):
		return &"owned"
	if not EconomyState.spend(price(id)):
		return &"poor"
	grant(id)
	return &"ok"


## Gives an upgrade for free (tests, gifts).
func grant(id: StringName) -> void:
	if UPGRADES.has(id) and not has(id):
		bought[id] = true
		upgrade_bought.emit(id)


func to_save() -> Dictionary:
	var list: Array[String] = []
	for id: StringName in bought:
		list.append(String(id))
	return {"bought": list}


func from_save(d: Dictionary) -> void:
	reset()
	var list: Array = d.get("bought", [])
	for entry: Variant in list:
		var id := StringName(str(entry))
		if UPGRADES.has(id):
			bought[id] = true
