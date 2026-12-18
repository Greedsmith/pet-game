extends Node
## Creatures: needs, activities, health, growth and stage changes, and the
## care you give them (technical design §6). Views only call these methods
## and listen to the signals.
##
## Each tick, in order: the activity (forced by needs, ended, or newly
## chosen), need drain, what the activity gives back, health, bond, then
## growth (game design §6, §9).

signal creature_added(id: String)
signal creature_changed(id: String)
signal stage_changed(id: String, from_stage: int, to_stage: int)
signal activity_changed(id: String, activity: int)
signal sickness_changed(id: String, sick: bool)
signal fed(id: String, food_id: StringName)
signal petted(id: String)
signal played(id: String)
signal cleaned(id: String)
## It moved between the strip and the hall, or to another habitat segment.
signal moved(id: String)
## The creature shown in the focus panel changed ("" = none).
signal focus_changed(id: String)

## Above this hunger a creature turns food down.
const FULL_AT: float = 95.0
## Above this cleanliness the brush isn't needed.
const CLEAN_AT: float = 95.0
const LIKED_FOOD_HAPPINESS: float = 8.0
const PET_HAPPINESS: float = 12.0
## Sim seconds between pets that count (petting is never refused, it just
## stops adding happiness for a moment).
const PET_COOLDOWN: float = 30.0
const PLAY_HAPPINESS: float = 15.0
const PLAY_ENERGY: float = 8.0
const PLAY_HUNGER: float = 3.0
const PLAY_SECONDS: float = 20.0
const PLAY_COOLDOWN: float = 60.0
## A game needs at least this much energy.
const PLAY_MIN_ENERGY: float = 10.0
const CLEAN_AMOUNT: float = 40.0
const CLEAN_HAPPINESS: float = 3.0
const PET_BOND: float = 1.0
const FEED_BOND: float = 0.5
const PLAY_BOND: float = 1.0
const CLEAN_BOND: float = 0.5
## Bond fades by one point per this many hours of play (game design §9.1).
const BOND_DECAY_HOURS: float = 12.0
## Below this cleanliness a Proud creature's mood falls faster.
const DIRTY_BELOW: float = 40.0
## A Shy creature feels crowded with this many others in its habitat.
const CROWD: int = 2
## Happiness drains this much slower in a habitat that feels like home.
const HOME_MOOD: float = 0.75
## A creature drops Gleam about this often (in seconds of play), faster when
## happy (GLEAM_HAPPY_AT: ×1.5) and slower when glum (below GLEAM_GLUM_BELOW:
## ×0.5); never while asleep or sick. Older creatures drop more at once.
const GLEAM_SECONDS: float = 600.0
const GLEAM_HAPPY_AT: float = 70.0
const GLEAM_GLUM_BELOW: float = 30.0
const GLEAM_BY_STAGE: Dictionary[int, int] = {
	Enums.Stage.BABY: 1,
	Enums.Stage.CHILD: 1,
	Enums.Stage.TEEN: 2,
	Enums.Stage.ADULT: 3,
	Enums.Stage.ELDER: 3,
}
const MAX_NAME_LENGTH: int = 24
## Care actions the focus panel offers (its Info button is always there).
const CARE_ACTIONS: Array[StringName] = [&"feed", &"pet", &"play", &"clean"]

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


## Creatures on the strip that the clock moves (not in the hall).
func active_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in ids():
		var c := creatures[id]
		if c.status == Enums.Status.ACTIVE and c.location == Enums.Location.STRIP:
			out.append(id)
	return out


func strip_count() -> int:
	return active_ids().size()


## Creatures on the strip per habitat segment.
func segment_counts() -> Array[int]:
	var out: Array[int] = []
	out.resize(HabitatState.SEGMENTS)
	out.fill(0)
	for id: String in active_ids():
		var segment := creatures[id].segment_index
		if segment >= 0 and segment < out.size():
			out[segment] += 1
	return out


## Moves a creature on the strip to another habitat segment.
func move_to_segment(id: String, segment: int) -> bool:
	var c := get_creature(id)
	if c == null or segment < 0 or segment >= HabitatState.SEGMENTS:
		return false
	if c.segment_index != segment:
		c.segment_index = segment
		moved.emit(id)
	return true


## Sends a creature to the hall: it rests there, nothing drains or grows.
func send_to_hall(id: String) -> bool:
	var c := get_creature(id)
	if c == null or c.location == Enums.Location.HALL:
		return false
	c.location = Enums.Location.HALL
	_set_activity(c, Enums.Activity.IDLE, 0.0)
	moved.emit(id)
	if focus_id == id:
		var on_strip := active_ids()
		focus(on_strip[0] if not on_strip.is_empty() else "")
	return true


## Brings a creature from the hall back to the strip, if there's room.
func bring_to_strip(id: String) -> bool:
	var c := get_creature(id)
	if c == null or c.location != Enums.Location.HALL or strip_count() >= HabitatState.CAPACITY:
		return false
	c.location = Enums.Location.STRIP
	c.next_think_at = SimClock.sim_seconds + ActivityAI.THINK_SECONDS
	moved.emit(id)
	return true


## True if it lives in a habitat that suits its element.
func feels_at_home(id: String) -> bool:
	var c := get_creature(id)
	return c != null and HabitatState.is_home(c.segment_index, c.species_id)


func add_from_egg(egg: EggInstance) -> CreatureInstance:
	var c := CreatureInstance.new()
	c.id = GameState.next_id("cr")
	c.species_id = egg.species_id
	c.stage = Enums.Stage.BABY
	c.needs = Needs.fresh()
	c.traits = Traits.roll(GameState.rng)
	c.next_think_at = SimClock.sim_seconds + ActivityAI.THINK_SECONDS
	c.hatched_at_unix = Time.get_unix_time_from_system()
	c.name = suggest_name(egg.species_id)
	c.segment_index = HabitatState.best_segment(c.species_id, segment_counts())
	# A full strip: the newborn rests in the hall until you swap it in.
	c.location = Enums.Location.STRIP if strip_count() < HabitatState.CAPACITY else Enums.Location.HALL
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


# =============================================================================
# The tick
# =============================================================================

func advance(dt: float) -> void:
	var night := WorldState.is_night()
	var active := active_ids()
	var counts := segment_counts()
	for id: String in active:
		var c := creatures[id]
		_update_activity(c, night, active)
		Needs.drain(c.needs, c.stage, dt, _drain_factors(c, counts))
		_apply_activity(c, dt)
		_update_health(c, dt)
		c.bond = maxf(0.0, c.bond - dt / (BOND_DECAY_HOURS * 3600.0))
		_track_care(c, dt)
		_grow(c, Growth.earned(dt, growth_rate_of(id)))
		_drop_gleam(c, dt)
		creature_changed.emit(c.id)


func _update_activity(c: CreatureInstance, night: bool, active: Array[String]) -> void:
	var now := SimClock.sim_seconds
	var forced := ActivityAI.forced(c)
	if forced >= 0:
		# A forced state overrides whatever it was doing (falling asleep at 0
		# Energy, getting sick, sulking), except sleep isn't cut short by a sulk.
		if c.activity != forced and not (c.activity == Enums.Activity.SLEEP and forced == Enums.Activity.SULK):
			_set_activity(c, forced, 0.0)
		return
	if c.activity != Enums.Activity.IDLE and ActivityAI.should_end(c, now, night):
		_set_activity(c, Enums.Activity.IDLE, 0.0)
	if c.activity != Enums.Activity.IDLE or now < c.next_think_at:
		return
	c.next_think_at = now + ActivityAI.THINK_SECONDS
	var partner := _free_friend(c, active)
	var species := ContentDB.get_species(c.species_id)
	var options := {
		"friend": partner != "",
		"feeder": UpgradeState.has(&"auto_feeder") and HabitatState.feeder_servings() > 0,
		"pond": true,
		"water_lover": species != null and species.water_lover,
	}
	var pick := ActivityAI.choose(c, night, options, GameState.rng)
	var activity: int = pick["activity"]
	if activity == Enums.Activity.IDLE:
		return
	if activity == Enums.Activity.EAT and not _eat_from_feeder(c):
		return
	if activity == Enums.Activity.PLAY:
		# Games are played together: the friend joins for the same time.
		var friend := creatures[partner]
		c.play_partner = partner
		friend.play_partner = c.id
		_set_activity(friend, Enums.Activity.PLAY, pick["seconds"])
	_set_activity(c, activity, pick["seconds"])


## Another awake, idle creature in the same habitat to play with ("" if none).
func _free_friend(c: CreatureInstance, active: Array[String]) -> String:
	for id: String in active:
		var other := creatures[id]
		if other != c and other.segment_index == c.segment_index and other.activity == Enums.Activity.IDLE and other.needs.get(&"energy", 0.0) >= ActivityAI.PLAY_ENERGY_MIN:
			return id
	return ""


func _set_activity(c: CreatureInstance, activity: int, seconds: float) -> void:
	c.activity = activity
	c.activity_until = SimClock.sim_seconds + seconds if seconds > 0.0 else 0.0
	if activity != Enums.Activity.PLAY:
		c.play_partner = ""
	activity_changed.emit(c.id, activity)


## Traits × activity × mood, per need.
func _drain_factors(c: CreatureInstance, counts: Array[int]) -> Dictionary:
	var out := {}
	var by_activity := Needs.activity_factors(c.activity)
	for need: StringName in Needs.DRAIN_HOURS:
		out[need] = Traits.factor(c.traits, StringName("drain_%s" % need)) * float(by_activity.get(need, 1.0))
	var mood := 1.0
	if c.needs.get(&"cleanliness", 100.0) <= 0.0:
		mood *= Needs.DIRTY_MOOD
	if c.needs.get(&"cleanliness", 100.0) < DIRTY_BELOW:
		mood *= Traits.factor(c.traits, &"dirty_mood")
	var neighbours: int = (counts[c.segment_index] if c.segment_index < counts.size() else 0) - 1
	if neighbours >= CROWD:
		mood *= Traits.factor(c.traits, &"crowd_mood")
	if HabitatState.is_home(c.segment_index, c.species_id):
		mood *= HOME_MOOD
	out[&"happiness"] = float(out[&"happiness"]) * mood
	return out


## What the activity gives back this tick: sleep restores energy, a game
## lifts the mood, a bath cleans.
func _apply_activity(c: CreatureInstance, dt: float) -> void:
	match c.activity:
		Enums.Activity.SLEEP:
			c.needs[&"energy"] = minf(100.0, c.needs.get(&"energy", 0.0) + Needs.sleep_rate(false) * dt)
		Enums.Activity.SICK:
			c.needs[&"energy"] = minf(100.0, c.needs.get(&"energy", 0.0) + Needs.sleep_rate(true) * dt)
		Enums.Activity.PLAY:
			var gain := ActivityAI.PLAY_HAPPINESS_RATE * Traits.factor(c.traits, &"play_happiness") * dt
			c.needs[&"happiness"] = minf(100.0, c.needs.get(&"happiness", 0.0) + gain)
		Enums.Activity.BATHE:
			var in_water := c.activity_until <= 0.0 or SimClock.sim_seconds >= c.activity_until - ActivityAI.BATHE_SECONDS + ActivityAI.BATHE_WALK
			if in_water:
				c.needs[&"cleanliness"] = minf(100.0, c.needs.get(&"cleanliness", 0.0) + ActivityAI.BATHE_RATE * dt)


func _update_health(c: CreatureInstance, dt: float) -> void:
	c.hunger_zero_seconds = c.hunger_zero_seconds + dt if c.needs.get(&"hunger", 1.0) <= 0.0 else 0.0
	c.dirt_zero_seconds = c.dirt_zero_seconds + dt if c.needs.get(&"cleanliness", 1.0) <= 0.0 else 0.0
	var resting := c.activity == Enums.Activity.SLEEP or c.activity == Enums.Activity.SICK
	var rate := Needs.health_rate(c.hunger_zero_seconds, c.dirt_zero_seconds, resting, Traits.factor(c.traits, &"health_loss"))
	c.needs[&"health"] = clampf(c.needs.get(&"health", 100.0) + rate * dt, 0.0, 100.0)
	_check_sickness(c)


func _check_sickness(c: CreatureInstance) -> void:
	var health: float = c.needs.get(&"health", 100.0)
	if not c.sick and health < Needs.SICK_BELOW:
		c.sick = true
		sickness_changed.emit(c.id, true)
	elif c.sick and health >= Needs.CURED_AT:
		c.sick = false
		sickness_changed.emit(c.id, false)


func _track_care(c: CreatureInstance, dt: float) -> void:
	var values := Needs.values(c.needs)
	var satisfaction := 0.0
	for v: float in values:
		satisfaction += v
	c.stage_care_sum += satisfaction / maxf(1.0, values.size()) * dt
	c.stage_seconds += dt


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


# =============================================================================
# Care
# =============================================================================

## Returns &"ok", &"full" (not hungry), &"well" (medicine for a healthy
## creature) or &"unknown". Food wakes a sleeping creature.
## Feeds it one item from the pantry: ok / full / well (medicine for a
## healthy creature) / none (you have none left) / unknown.
func feed(id: String, food_id: StringName) -> StringName:
	var c := get_creature(id)
	var food := ContentDB.get_food(food_id)
	if c == null or food == null:
		return &"unknown"
	if food.restores.has(&"hunger") and c.needs.get(&"hunger", 0.0) >= FULL_AT:
		return &"full"
	if not food.restores.has(&"hunger") and food.restores.has(&"health") and c.needs.get(&"health", 0.0) >= 100.0:
		return &"well"
	if not InventoryState.take(food_id):
		return &"none"
	_eat(c, food)
	_bond(c, FEED_BOND)
	_wake(c)
	fed.emit(id, food_id)
	creature_changed.emit(id)
	return &"ok"


## What eating does, from your hand or the feeder.
func _eat(c: CreatureInstance, food: FoodData) -> void:
	for need: StringName in food.restores:
		c.needs[need] = clampf(c.needs.get(need, 0.0) + food.restores[need], 0.0, 100.0)
	if likes(c, food):
		var joy := LIKED_FOOD_HAPPINESS * Traits.factor(c.traits, &"liked_food_happiness")
		c.needs[&"happiness"] = minf(100.0, c.needs.get(&"happiness", 0.0) + joy)
	_check_sickness(c)


## Starts a meal at the feeder: takes a serving (a liked one if there is one).
## False if the feeder is empty.
func _eat_from_feeder(c: CreatureInstance) -> bool:
	var species := ContentDB.get_species(c.species_id)
	var item := HabitatState.take_serving(species.diet_likes if species != null else ([] as Array[StringName]))
	var food := ContentDB.get_food(item)
	if food == null:
		return false
	_eat(c, food)
	fed.emit(c.id, item)
	return true


## Drops Gleam every so often (more when happy) where it stands.
func _drop_gleam(c: CreatureInstance, dt: float) -> void:
	if c.activity == Enums.Activity.SLEEP or c.sick:
		return
	var happiness: float = c.needs.get(&"happiness", 0.0)
	var rate := 1.5 if happiness >= GLEAM_HAPPY_AT else (0.5 if happiness < GLEAM_GLUM_BELOW else 1.0)
	c.gleam_progress += dt * rate * Traits.factor(c.traits, &"gleam_drop")
	if c.gleam_progress >= GLEAM_SECONDS:
		c.gleam_progress -= GLEAM_SECONDS
		EconomyState.add_drop(GLEAM_BY_STAGE.get(c.stage, 1), c.segment_index, c.id)


func likes(c: CreatureInstance, food: FoodData) -> bool:
	var species := ContentDB.get_species(c.species_id)
	return species != null and food.diet_tag in species.diet_likes


## The food you'd give it from the pantry: a liked one first (&"" if you
## have no food). Never medicine.
func best_food_for(id: String) -> StringName:
	var c := get_creature(id)
	if c == null:
		return &""
	var fallback: StringName = &""
	for food: FoodData in ContentDB.foods.values():
		if not food.restores.has(&"hunger") or InventoryState.count(food.id) <= 0:
			continue
		if likes(c, food):
			return food.id
		if fallback == &"":
			fallback = food.id
	return fallback


## True if the pet counted (it adds happiness at most every PET_COOLDOWN).
## Petting never wakes a sleeping creature.
func pet(id: String) -> bool:
	var c := get_creature(id)
	if c == null or SimClock.sim_seconds - c.last_pet_at < PET_COOLDOWN:
		return false
	c.last_pet_at = SimClock.sim_seconds
	var joy := PET_HAPPINESS * Traits.factor(c.traits, &"pet_happiness")
	c.needs[&"happiness"] = minf(100.0, c.needs.get(&"happiness", 0.0) + joy)
	_bond(c, PET_BOND)
	petted.emit(id)
	creature_changed.emit(id)
	return true


## A game with you. Returns &"ok", &"tired" (energy below PLAY_MIN_ENERGY),
## &"sick", &"again" (played less than PLAY_COOLDOWN ago) or &"unknown".
func play(id: String) -> StringName:
	var c := get_creature(id)
	if c == null:
		return &"unknown"
	if c.sick:
		return &"sick"
	if c.needs.get(&"energy", 0.0) < PLAY_MIN_ENERGY:
		return &"tired"
	if SimClock.sim_seconds - c.last_play_at < PLAY_COOLDOWN:
		return &"again"
	c.last_play_at = SimClock.sim_seconds
	var joy := PLAY_HAPPINESS * Traits.factor(c.traits, &"play_happiness")
	c.needs[&"happiness"] = minf(100.0, c.needs.get(&"happiness", 0.0) + joy)
	c.needs[&"energy"] = maxf(0.0, c.needs.get(&"energy", 0.0) - PLAY_ENERGY)
	c.needs[&"hunger"] = maxf(0.0, c.needs.get(&"hunger", 0.0) - PLAY_HUNGER)
	_bond(c, PLAY_BOND)
	_set_activity(c, Enums.Activity.PLAY, PLAY_SECONDS)
	played.emit(id)
	creature_changed.emit(id)
	return &"ok"


## A brush. Returns &"ok", &"clean" (already clean) or &"unknown".
func clean(id: String) -> StringName:
	var c := get_creature(id)
	if c == null:
		return &"unknown"
	if c.needs.get(&"cleanliness", 0.0) >= CLEAN_AT:
		return &"clean"
	c.needs[&"cleanliness"] = minf(100.0, c.needs.get(&"cleanliness", 0.0) + CLEAN_AMOUNT)
	c.needs[&"happiness"] = minf(100.0, c.needs.get(&"happiness", 0.0) + CLEAN_HAPPINESS)
	_bond(c, CLEAN_BOND)
	cleaned.emit(id)
	creature_changed.emit(id)
	return &"ok"


func _bond(c: CreatureInstance, amount: float) -> void:
	c.bond = minf(100.0, c.bond + amount * Traits.factor(c.traits, &"bond_gain"))


func _wake(c: CreatureInstance) -> void:
	if c.activity == Enums.Activity.SLEEP:
		_set_activity(c, Enums.Activity.IDLE, 0.0)
		c.next_think_at = SimClock.sim_seconds + ActivityAI.THINK_SECONDS


func rename(id: String, new_name: String) -> bool:
	var c := get_creature(id)
	var clean_name := new_name.strip_edges().left(MAX_NAME_LENGTH)
	if c == null or clean_name == "":
		return false
	c.name = clean_name
	creature_changed.emit(id)
	return true


## Current growth speed (care multiplier with bond, halved while starving or
## sick, with the teaching aura of an elder in the same habitat for the young).
func growth_rate_of(id: String) -> float:
	var c := get_creature(id)
	if c == null:
		return 1.0
	var rate := Growth.growth_rate(c.needs, c.bond, c.sick)
	if c.stage <= Enums.Stage.TEEN:
		for other_id: String in active_ids():
			var other := creatures[other_id]
			if other.stage == Enums.Stage.ELDER and other.segment_index == c.segment_index:
				return rate * Growth.TEACHING_AURA
	return rate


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
	# Creatures from before personalities (M1) get theirs now.
	for id: String in ids():
		if creatures[id].traits.is_empty():
			creatures[id].traits = Traits.roll(GameState.rng)
	var saved_focus := str(d.get("focus", ""))
	focus_id = saved_focus if creatures.has(saved_focus) else ""
	# Saves from before the focus panel: look after the first creature.
	if focus_id == "" and not creatures.is_empty() and not d.has("focus"):
		focus_id = ids()[0]
