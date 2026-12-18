extends Node
## The strip's layout (technical design §6): its habitat segments, the biome
## of each, and how many creatures the strip holds. The rest rest in the
## Sanctuary hall (stasis: nothing drains, nothing grows) until you swap
## them in from the Journal (game design §3.5).
##
## Also the strip's two fixtures: the pond, which catches a fish every 20
## minutes of play (up to POND_CAP; click it to collect them), and the
## auto-feeder (an upgrade), which holds servings you fill from the pantry.

signal layout_changed
signal pond_changed(fish: int)
signal feeder_changed(servings: int)

const POND_FISH_SECONDS: float = 1200.0
const POND_CAP: int = 4
const FEEDER_CAPACITY: int = 8

const SEGMENTS: int = 2
const DEFAULT_BIOMES: Array[StringName] = [&"meadow", &"volcano"]
## Creatures on the strip at the start (upgrades raise it later, M6).
const CAPACITY: int = 4

var biomes: Array[StringName] = DEFAULT_BIOMES.duplicate()
var pond_fish: int = 0
var pond_progress: float = 0.0
## Servings in the auto-feeder, by item id.
var feeder: Dictionary[StringName, int] = {}


func reset() -> void:
	biomes = DEFAULT_BIOMES.duplicate()
	pond_fish = 0
	pond_progress = 0.0
	feeder.clear()


func advance(dt: float) -> void:
	if pond_fish >= POND_CAP:
		return
	pond_progress += dt
	if pond_progress >= POND_FISH_SECONDS:
		pond_progress -= POND_FISH_SECONDS
		pond_fish += 1
		if pond_fish >= POND_CAP:
			pond_progress = 0.0
		pond_changed.emit(pond_fish)


## Moves the pond's fish into the pantry. Returns how many.
func collect_pond() -> int:
	var caught := pond_fish
	if caught > 0:
		pond_fish = 0
		InventoryState.add(&"pond_fish", caught)
		pond_changed.emit(0)
	return caught


func feeder_servings() -> int:
	var total := 0
	for id: StringName in feeder:
		total += feeder[id]
	return total


## Puts one item from the pantry into the feeder. False if it's full, not
## food, or you have none.
func put_in_feeder(item: StringName) -> bool:
	var food := ContentDB.get_food(item)
	if food == null or not food.restores.has(&"hunger") or feeder_servings() >= FEEDER_CAPACITY:
		return false
	if not InventoryState.take(item):
		return false
	feeder[item] = feeder.get(item, 0) + 1
	feeder_changed.emit(feeder_servings())
	return true


## Fills the feeder from the pantry, a bit of each food in turn (no spices
## or medicine while there are staples). Returns how many servings went in.
func fill_feeder() -> int:
	if not UpgradeState.has(&"auto_feeder"):
		return 0
	var moved := 0
	for pass_staples: bool in [true, false]:
		var progress := true
		while progress and feeder_servings() < FEEDER_CAPACITY:
			progress = false
			for food: FoodData in ContentDB.foods.values():
				if feeder_servings() >= FEEDER_CAPACITY:
					break
				if pass_staples and food.diet_tag == &"spice":
					continue
				if put_in_feeder(food.id):
					moved += 1
					progress = true
	return moved


## Takes a serving for a creature: one it likes if there is one.
func take_serving(likes: Array[StringName]) -> StringName:
	var pick: StringName = &""
	for id: StringName in feeder:
		if feeder[id] <= 0:
			continue
		var food := ContentDB.get_food(id)
		if food != null and food.diet_tag in likes:
			pick = id
			break
		if pick == &"":
			pick = id
	if pick == &"":
		return &""
	feeder[pick] -= 1
	if feeder[pick] <= 0:
		feeder.erase(pick)
	feeder_changed.emit(feeder_servings())
	return pick


func get_biome(segment: int) -> BiomeData:
	if segment < 0 or segment >= biomes.size():
		return null
	return ContentDB.get_biome(biomes[segment])


func set_biome(segment: int, biome_id: StringName) -> bool:
	if segment < 0 or segment >= biomes.size() or ContentDB.get_biome(biome_id) == null:
		return false
	if biomes[segment] != biome_id:
		biomes[segment] = biome_id
		layout_changed.emit()
	return true


## True if `species_id` feels at home in this segment: its element (until
## creatures have their own, M3: the species' default) is the biome's.
func is_home(segment: int, species_id: StringName) -> bool:
	var biome := get_biome(segment)
	var species := ContentDB.get_species(species_id)
	if biome == null or species == null or species.elements.is_empty():
		return false
	return species.elements[0] in biome.elements


## Where a newcomer goes: a segment that feels like home, the emptier one
## if both or neither do. `counts` = creatures per segment.
func best_segment(species_id: StringName, counts: Array[int]) -> int:
	var best := 0
	var best_score := -INF
	for segment: int in biomes.size():
		var score := (100.0 if is_home(segment, species_id) else 0.0) - (counts[segment] if segment < counts.size() else 0)
		if score > best_score:
			best_score = score
			best = segment
	return best


func to_save() -> Dictionary:
	var list: Array[String] = []
	for b: StringName in biomes:
		list.append(String(b))
	var servings := {}
	for id: StringName in feeder:
		servings[String(id)] = feeder[id]
	return {"biomes": list, "pond_fish": pond_fish, "pond_progress": pond_progress, "feeder": servings}


func from_save(d: Dictionary) -> void:
	reset()
	var list: Array = d.get("biomes", [])
	for i: int in mini(list.size(), SEGMENTS):
		var id := StringName(str(list[i]))
		if ContentDB.get_biome(id) != null:
			biomes[i] = id
	pond_fish = clampi(int(d.get("pond_fish", 0)), 0, POND_CAP)
	pond_progress = clampf(float(d.get("pond_progress", 0.0)), 0.0, POND_FISH_SECONDS)
	var servings: Dictionary = d.get("feeder", {})
	for key: Variant in servings:
		var id := StringName(str(key))
		if ContentDB.get_food(id) != null and int(servings[key]) > 0:
			feeder[id] = int(servings[key])
