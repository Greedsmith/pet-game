extends Node
## Creatures: needs, growth and stage changes, feeding, petting (technical
## design §6). Views only call these methods and listen to the signals.

signal creature_added(id: String)
signal creature_changed(id: String)
signal stage_changed(id: String, from_stage: int, to_stage: int)
signal fed(id: String, food_id: StringName)
signal petted(id: String)
## The creature shown in the focus panel changed ("" = none).
signal focus_changed(id: String)

## Above this hunger a creature turns food down.
const FULL_AT: float = 95.0
const LIKED_FOOD_HAPPINESS: float = 8.0
const PET_HAPPINESS: float = 12.0
## Sim seconds between pets that count (petting is never refused, it just
## stops adding happiness for a moment).
const PET_COOLDOWN: float = 30.0
const PET_BOND: float = 1.0
const FEED_BOND: float = 0.5
const MAX_NAME_LENGTH: int = 24
## Care actions the focus panel offers (its Info button is always there).
const CARE_ACTIONS: Array[StringName] = [&"feed", &"pet"]

var creatures: Dictionary[String, CreatureInstance] = {}
## The creature you're looking after (game design §3.2): the last one you
## clicked or picked, and every newborn. "" until the first hatch.
var focus_id: String = ""


func reset() -> void:
	creatures.clear()
	focus_id = ""


## Shows `id` in the focus panel. Unknown ids are ignored.
func focus(id: String) -> void:
	if id == focus_id or (id != "" and not creatures.has(id)):
		return
	focus_id = id
	focus_changed.emit(id)


func get_creature(id: String) -> CreatureInstance:
	return creatures.get(id, null)


## Ids in hatch order.
func ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(creatures.keys())
	out.sort()
	return out


func add_from_egg(egg: EggInstance) -> CreatureInstance:
	var c := CreatureInstance.new()
	c.id = GameState.next_id("cr")
	c.species_id = egg.species_id
	c.stage = Enums.Stage.BABY
	c.needs = Needs.fresh()
	c.hatched_at_unix = Time.get_unix_time_from_system()
	c.name = suggest_name(egg.species_id)
	creatures[c.id] = c
	creature_added.emit(c.id)
	# A newborn needs you most: it takes over the focus panel.
	focus(c.id)
	return c


## A name from the species' list that nobody here has yet.
func suggest_name(species_id: StringName) -> String:
	var species := ContentDB.get_species(species_id)
	var taken: Dictionary[String, bool] = {}
	for c: CreatureInstance in creatures.values():
		taken[c.name] = true
	var free: Array[String] = []
	if species != null:
		for n: String in ContentDB.name_list(species.name_list):
			if not taken.has(n):
				free.append(n)
	if not free.is_empty():
		return free[GameState.rng.randi_range(0, free.size() - 1)]
	var base := species.display_name if species != null else "Creature"
	return "%s %d" % [base, creatures.size() + 1]


func advance(dt: float) -> void:
	for c: CreatureInstance in creatures.values():
		if c.status != Enums.Status.ACTIVE or c.location != Enums.Location.STRIP:
			continue
		Needs.drain(c.needs, c.stage, dt)
		var values := Needs.values(c.needs)
		var satisfaction := 0.0
		for v: float in values:
			satisfaction += v
		c.stage_care_sum += satisfaction / maxf(1.0, values.size()) * dt
		c.stage_seconds += dt
		_grow(c, Growth.earned(dt, Growth.growth_rate(c.needs)))
		creature_changed.emit(c.id)


func _grow(c: CreatureInstance, hours: float) -> void:
	c.growth += hours
	var rarity := _rarity_of(c)
	while c.stage < Enums.Stage.ELDER and c.growth >= Growth.stage_hours(c.stage, rarity) - EggState.ROUNDING_HOURS:
		c.growth = maxf(0.0, c.growth - Growth.stage_hours(c.stage, rarity))
		var from := c.stage
		c.stage = Growth.next_stage(c.stage)
		c.care_history.append(c.stage_care_sum / maxf(1.0, c.stage_seconds))
		c.stage_care_sum = 0.0
		c.stage_seconds = 0.0
		stage_changed.emit(c.id, from, c.stage)


## Returns &"ok", &"full" or &"unknown".
func feed(id: String, food_id: StringName) -> StringName:
	var c := get_creature(id)
	var food := ContentDB.get_food(food_id)
	if c == null or food == null:
		return &"unknown"
	if c.needs.get(&"hunger", 0.0) >= FULL_AT:
		return &"full"
	for need: StringName in food.restores:
		c.needs[need] = minf(100.0, c.needs.get(need, 0.0) + food.restores[need])
	if likes(c, food):
		c.needs[&"happiness"] = minf(100.0, c.needs.get(&"happiness", 0.0) + LIKED_FOOD_HAPPINESS)
	c.bond = minf(100.0, c.bond + FEED_BOND)
	fed.emit(id, food_id)
	creature_changed.emit(id)
	return &"ok"


func likes(c: CreatureInstance, food: FoodData) -> bool:
	var species := ContentDB.get_species(c.species_id)
	return species != null and food.diet_tag in species.diet_likes


## The food this creature would pick: a liked one first.
func best_food_for(id: String) -> StringName:
	var c := get_creature(id)
	if c == null:
		return &""
	var fallback: StringName = &""
	for food: FoodData in ContentDB.foods.values():
		if likes(c, food):
			return food.id
		if fallback == &"":
			fallback = food.id
	return fallback


## True if the pet counted (it adds happiness at most every PET_COOLDOWN).
func pet(id: String) -> bool:
	var c := get_creature(id)
	if c == null or SimClock.sim_seconds - c.last_pet_at < PET_COOLDOWN:
		return false
	c.last_pet_at = SimClock.sim_seconds
	c.needs[&"happiness"] = minf(100.0, c.needs.get(&"happiness", 0.0) + PET_HAPPINESS)
	c.bond = minf(100.0, c.bond + PET_BOND)
	petted.emit(id)
	creature_changed.emit(id)
	return true


func rename(id: String, new_name: String) -> bool:
	var c := get_creature(id)
	var clean := new_name.strip_edges().left(MAX_NAME_LENGTH)
	if c == null or clean == "":
		return false
	c.name = clean
	creature_changed.emit(id)
	return true


## Current growth speed (care multiplier, halved while starving).
func growth_rate_of(id: String) -> float:
	var c := get_creature(id)
	return Growth.growth_rate(c.needs) if c != null else 1.0


## Growth hours still needed for the next stage (INF for elders).
func growth_hours_left(id: String) -> float:
	var c := get_creature(id)
	if c == null:
		return INF
	return maxf(0.0, Growth.stage_hours(c.stage, _rarity_of(c)) - c.growth)


func _rarity_of(c: CreatureInstance) -> int:
	var species := ContentDB.get_species(c.species_id)
	return species.rarity if species != null else Enums.Rarity.UNCOMMON


func to_save() -> Dictionary:
	var list: Array[Dictionary] = []
	for id: String in ids():
		list.append(creatures[id].to_dict())
	return {"creatures": list, "focus": focus_id}


func from_save(d: Dictionary) -> void:
	creatures.clear()
	var list: Array = d.get("creatures", [])
	for entry: Variant in list:
		if entry is Dictionary:
			var c := CreatureInstance.from_dict(entry)
			if c.id != "":
				creatures[c.id] = c
	var saved_focus := str(d.get("focus", ""))
	focus_id = saved_focus if creatures.has(saved_focus) else ""
	# Saves from before the focus panel: look after the first creature.
	if focus_id == "" and not creatures.is_empty() and not d.has("focus"):
		focus_id = ids()[0]
