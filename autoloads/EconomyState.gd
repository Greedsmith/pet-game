extends Node
## The wallet and the Gleam lying on the strip (technical design §6, game
## design §15). Creatures drop Gleam now and then (more when they're happy);
## you click a drop to pick it up. Past MAX_DROPS the oldest is picked up for
## you, so nothing is ever lost while you're away from the desk.

signal currency_changed(id: StringName, total: int)
signal drop_added(drop_id: String)
signal drop_collected(drop_id: String, amount: int)

const STARTING_GLEAM: int = 30
const MAX_DROPS: int = 8

var gleam: int = STARTING_GLEAM
## Gleam on the ground: {"id", "amount", "segment", "creature"}, oldest first.
var drops: Array[Dictionary] = []
var _next_drop: int = 1


func reset() -> void:
	gleam = STARTING_GLEAM
	drops.clear()
	_next_drop = 1


func add_gleam(amount: int) -> void:
	if amount == 0:
		return
	gleam = maxi(0, gleam + amount)
	currency_changed.emit(&"gleam", gleam)


## False (and nothing spent) if there isn't enough.
func spend(amount: int) -> bool:
	if amount < 0 or amount > gleam:
		return false
	add_gleam(-amount)
	return true


## A creature dropped Gleam where it stands.
func add_drop(amount: int, segment: int, creature_id: String) -> String:
	var id := "gd%d" % _next_drop
	_next_drop += 1
	drops.append({"id": id, "amount": amount, "segment": segment, "creature": creature_id})
	drop_added.emit(id)
	while drops.size() > MAX_DROPS:
		collect_drop(str(drops[0]["id"]))
	return id


## Picks a drop up. Returns the Gleam it held (0 if it's gone).
func collect_drop(drop_id: String) -> int:
	for i: int in drops.size():
		if drops[i]["id"] == drop_id:
			var amount: int = drops[i]["amount"]
			drops.remove_at(i)
			add_gleam(amount)
			drop_collected.emit(drop_id, amount)
			return amount
	return 0


func collect_all() -> int:
	var total := 0
	while not drops.is_empty():
		total += collect_drop(str(drops[0]["id"]))
	return total


func drop_ids() -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in drops:
		out.append(str(d["id"]))
	return out


func get_drop(drop_id: String) -> Dictionary:
	for d: Dictionary in drops:
		if d["id"] == drop_id:
			return d
	return {}


func to_save() -> Dictionary:
	return {"gleam": gleam, "drops": drops.duplicate(true), "next_drop": _next_drop}


func from_save(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return  # a save from before the economy: the starting wallet
	gleam = maxi(0, int(d.get("gleam", STARTING_GLEAM)))
	_next_drop = maxi(1, int(d.get("next_drop", 1)))
	var list: Array = d.get("drops", [])
	for entry: Variant in list:
		if entry is Dictionary and (entry as Dictionary).has("id"):
			var e: Dictionary = entry
			drops.append({"id": str(e["id"]), "amount": maxi(1, int(e.get("amount", 1))), "segment": int(e.get("segment", 0)), "creature": str(e.get("creature", ""))})
