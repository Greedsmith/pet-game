extends Node
## The travelling Peddler (game design §15; technical design §6). The first
## visit comes 20 minutes into a new game, then one every 3-6 hours of play;
## each stays 45 minutes. M2's stock: staples, a spice, a healing herb and an
## egg of a species you can have. The Peddler also buys your surplus at half
## price. (Upgrades such as the auto-feeder are bought any time, in the
## Journal: UpgradeState.)

signal peddler_arrived
signal peddler_left
signal stock_changed

const FIRST_VISIT_SECONDS: float = 20.0 * 60.0
const VISIT_EVERY_HOURS := Vector2(3.0, 6.0)
const STAY_SECONDS: float = 45.0 * 60.0
## Item id → [price in Gleam, how many per visit].
const STAPLES: Dictionary[StringName, Array] = {
	&"pond_fish": [4, 6],
	&"sunwheat": [3, 6],
	&"ember_pepper": [6, 3],
	&"healing_herb": [10, 2],
}
const EGG_PRICES: Dictionary[int, int] = {
	Enums.Rarity.COMMON: 80,
	Enums.Rarity.UNCOMMON: 120,
}
const SELL_SHARE: float = 0.5

var next_visit_at: float = FIRST_VISIT_SECONDS
## 0 while away; the sim time the Peddler leaves while here.
var here_until: float = 0.0
## What's for sale this visit: {"kind": "item"/"egg", "id", "price", "qty"}.
var stock: Array[Dictionary] = []


func reset() -> void:
	next_visit_at = FIRST_VISIT_SECONDS
	here_until = 0.0
	stock.clear()


func is_here() -> bool:
	return here_until > 0.0


func advance(_dt: float) -> void:
	var now := SimClock.sim_seconds
	if is_here():
		if now >= here_until:
			_leave(now)
	elif now >= next_visit_at:
		arrive()


## Starts a visit now (also the debug panel's "Call the Peddler").
func arrive() -> void:
	here_until = SimClock.sim_seconds + STAY_SECONDS
	stock = _roll_stock(GameState.rng)
	peddler_arrived.emit()
	stock_changed.emit()


func _leave(now: float) -> void:
	here_until = 0.0
	stock.clear()
	next_visit_at = now + GameState.rng.randf_range(VISIT_EVERY_HOURS.x, VISIT_EVERY_HOURS.y) * 3600.0
	peddler_left.emit()
	stock_changed.emit()


func _roll_stock(rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: StringName in STAPLES:
		out.append({"kind": "item", "id": String(id), "price": STAPLES[id][0], "qty": STAPLES[id][1]})
	var eggs: Array[StringName] = []
	for species: SpeciesData in ContentDB.species.values():
		if ContentDB.is_available(species.id) and EGG_PRICES.has(species.rarity):
			eggs.append(species.id)
	if not eggs.is_empty():
		var pick := eggs[rng.randi_range(0, eggs.size() - 1)]
		out.append({"kind": "egg", "id": String(pick), "price": EGG_PRICES[ContentDB.get_species(pick).rarity], "qty": 1})
	return out


## Buys one of stock line `index`: ok / away / gone / poor.
func buy(index: int) -> StringName:
	if not is_here():
		return &"away"
	if index < 0 or index >= stock.size() or int(stock[index]["qty"]) <= 0:
		return &"gone"
	var line := stock[index]
	var id := StringName(str(line["id"]))
	if not EconomyState.spend(int(line["price"])):
		return &"poor"
	match str(line["kind"]):
		"item":
			InventoryState.add(id)
		"egg":
			EggState.add_egg(id, Enums.Origin.PEDDLER)
	line["qty"] = int(line["qty"]) - 1
	stock_changed.emit()
	return &"ok"


## What the Peddler pays for one of your items (0: not buying it).
func sell_price(item: StringName) -> int:
	if not STAPLES.has(item):
		return 0
	return maxi(1, floori(int(STAPLES[item][0]) * SELL_SHARE))


## Sells `qty` of an item: ok / away / none / unwanted.
func sell(item: StringName, qty: int = 1) -> StringName:
	if not is_here():
		return &"away"
	if sell_price(item) <= 0:
		return &"unwanted"
	if not InventoryState.take(item, qty):
		return &"none"
	EconomyState.add_gleam(sell_price(item) * qty)
	return &"ok"


## Seconds of play until the next visit (0 while here).
func seconds_until_visit() -> float:
	return 0.0 if is_here() else maxf(0.0, next_visit_at - SimClock.sim_seconds)


func to_save() -> Dictionary:
	return {"next_visit_at": next_visit_at, "here_until": here_until, "stock": stock.duplicate(true)}


func from_save(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		# A save from before the Peddler: first visit 20 minutes from now.
		next_visit_at = SimClock.sim_seconds + FIRST_VISIT_SECONDS
		return
	next_visit_at = float(d.get("next_visit_at", FIRST_VISIT_SECONDS))
	here_until = maxf(0.0, float(d.get("here_until", 0.0)))
	var list: Array = d.get("stock", [])
	for entry: Variant in list:
		if entry is Dictionary:
			var e: Dictionary = entry
			stock.append({"kind": str(e.get("kind", "item")), "id": str(e.get("id", "")), "price": int(e.get("price", 0)), "qty": int(e.get("qty", 0))})
