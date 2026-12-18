extends TestSuite
## Habitats, the pond, the pantry, the auto-feeder, Gleam and the Peddler
## (game design §3, §9.1, §15).


func _hatch(species: StringName) -> String:
	var egg := EggState.add_egg(species, Enums.Origin.FOUND)
	egg.state = Enums.EggState.READY
	egg.incubator_index = -1
	return EggState.hatch(egg.id)


func test_creatures_move_into_a_habitat_that_suits_them() -> void:
	var dragon := CreatureState.get_creature(TestUtil.hatch_starter())
	check_eq(HabitatState.biomes[dragon.segment_index], &"volcano", "a fire dragon lives on the volcano")
	check(CreatureState.feels_at_home(dragon.id), "and feels at home there")
	var griffin := CreatureState.get_creature(_hatch(&"griffin"))
	check_eq(HabitatState.biomes[griffin.segment_index], &"meadow", "an air griffin lives in the meadow")
	var kelpie := CreatureState.get_creature(_hatch(&"kelpie"))
	check(not CreatureState.feels_at_home(kelpie.id), "no lake shore yet for a kelpie")
	check(CreatureState.move_to_segment(kelpie.id, 1), "can be moved")
	check_eq(kelpie.segment_index, 1, "moved")


func test_home_slows_the_mood_drain() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.traits.clear()
	c.needs[&"energy"] = 100.0
	CreatureState.move_to_segment(id, 1)  # volcano: home
	c.needs[&"happiness"] = 80.0
	SimClock.advance_world(600.0, 10.0)
	var at_home: float = 80.0 - c.needs[&"happiness"]
	CreatureState.move_to_segment(id, 0)  # meadow
	c.needs[&"happiness"] = 80.0
	c.needs[&"energy"] = 100.0
	SimClock.advance_world(600.0, 10.0)
	var away: float = 80.0 - c.needs[&"happiness"]
	check_near(at_home / away, CreatureState.HOME_MOOD, "a quarter slower at home", 0.05)


func test_the_strip_holds_four_and_the_rest_rest_in_the_hall() -> void:
	var ids: Array[String] = [TestUtil.hatch_starter()]
	for species: StringName in [&"griffin", &"kelpie", &"salamander", &"griffin"]:
		ids.append(_hatch(species))
	check_eq(CreatureState.strip_count(), HabitatState.CAPACITY, "four on the strip")
	var fifth := CreatureState.get_creature(ids[4])
	check_eq(fifth.location, Enums.Location.HALL, "the fifth waits in the hall")
	var growth := fifth.growth
	SimClock.advance_world(3600.0, 60.0)
	check_eq(fifth.growth, growth, "nothing happens in the hall")
	check(not CreatureState.bring_to_strip(fifth.id), "no room yet")
	check(CreatureState.send_to_hall(ids[0]), "swap one out")
	check(CreatureState.bring_to_strip(fifth.id), "and the other in")
	check_eq(CreatureState.strip_count(), HabitatState.CAPACITY, "still four")


func test_feeding_uses_the_pantry() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	var fish := InventoryState.count(&"pond_fish")
	check(fish > 0, "a new game has fish")
	c.needs[&"hunger"] = 10.0
	check_eq(CreatureState.feed(id, &"pond_fish"), &"ok", "eats")
	check_eq(InventoryState.count(&"pond_fish"), fish - 1, "one fish used")
	InventoryState.take(&"sunwheat", InventoryState.count(&"sunwheat"))
	c.needs[&"hunger"] = 10.0
	check_eq(CreatureState.feed(id, &"sunwheat"), &"none", "none left")
	check_eq(CreatureState.best_food_for(id), &"pond_fish", "picks food you have")
	InventoryState.take(&"pond_fish", InventoryState.count(&"pond_fish"))
	InventoryState.take(&"ember_pepper", InventoryState.count(&"ember_pepper"))
	check_eq(CreatureState.best_food_for(id), &"", "nothing to give")


func test_the_pond_catches_fish_up_to_a_cap() -> void:
	SimClock.advance_world(HabitatState.POND_FISH_SECONDS * 2.0 + 1.0, 60.0)
	check_eq(HabitatState.pond_fish, 2, "a fish every 20 minutes")
	SimClock.advance_world(HabitatState.POND_FISH_SECONDS * 10.0, 60.0)
	check_eq(HabitatState.pond_fish, HabitatState.POND_CAP, "up to the cap")
	var before := InventoryState.count(&"pond_fish")
	check_eq(HabitatState.collect_pond(), HabitatState.POND_CAP, "collected")
	check_eq(InventoryState.count(&"pond_fish"), before + HabitatState.POND_CAP, "into the pantry")
	check_eq(HabitatState.pond_fish, 0, "the pond is empty again")


func test_hungry_creatures_eat_from_the_feeder() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.traits.clear()
	check_eq(HabitatState.fill_feeder(), 0, "no feeder yet")
	UpgradeState.grant(&"auto_feeder")
	var filled := HabitatState.fill_feeder()
	check_eq(filled, HabitatState.FEEDER_CAPACITY, "filled to capacity")
	check_eq(HabitatState.feeder.get(&"pond_fish", 0), HabitatState.feeder.get(&"sunwheat", 0), "a bit of each staple")
	c.needs[&"hunger"] = 20.0
	c.needs[&"energy"] = 100.0
	SimClock.advance_world(ActivityAI.THINK_SECONDS + 1.0)
	check_eq(c.activity, Enums.Activity.EAT, "goes to eat")
	check(c.needs[&"hunger"] > 50.0, "and is fed")
	check_eq(HabitatState.feeder_servings(), filled - 1, "one serving used")


func test_happy_creatures_drop_more_gleam() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.traits.clear()
	EconomyState.drops.clear()
	for i: int in 6:
		TestUtil.set_needs(id, 100.0)
		SimClock.advance_world(600.0, 10.0)
	var happy := EconomyState.drops.size()
	check(happy >= 8, "about 9 drops an hour when happy (%d)" % happy)
	check(happy <= EconomyState.MAX_DROPS, "never more than %d on the ground" % EconomyState.MAX_DROPS)
	var gleam := EconomyState.gleam
	check(EconomyState.gleam > EconomyState.STARTING_GLEAM, "the overflow was picked up for you")
	var total := EconomyState.collect_all()
	check(total > 0, "collected")
	check_eq(EconomyState.gleam, gleam + total, "into the wallet")
	c.activity = Enums.Activity.SLEEP
	c.activity_until = 0.0
	c.needs[&"energy"] = 5.0
	var progress := c.gleam_progress
	CreatureState.advance(60.0)
	check_eq(c.gleam_progress, progress, "nothing while asleep")


func test_the_peddler_visits_sells_and_buys() -> void:
	check(not PeddlerState.is_here(), "not at first")
	SimClock.advance_world(PeddlerState.FIRST_VISIT_SECONDS + 1.0, 60.0)
	check(PeddlerState.is_here(), "arrives 20 minutes in")
	var fish_line := -1
	var egg_line := -1
	for i: int in PeddlerState.stock.size():
		var line := PeddlerState.stock[i]
		if line["id"] == "pond_fish":
			fish_line = i
		elif line["kind"] == "egg":
			egg_line = i
	check(fish_line >= 0 and egg_line >= 0, "sells fish and an egg")
	EconomyState.gleam = 100
	var fish := InventoryState.count(&"pond_fish")
	check_eq(PeddlerState.buy(fish_line), &"ok", "buys a fish")
	check_eq(InventoryState.count(&"pond_fish"), fish + 1, "fish in the pantry")
	check_eq(EconomyState.gleam, 100 - 4, "paid")
	EconomyState.gleam = 0
	check_eq(PeddlerState.buy(egg_line), &"poor", "can't afford the egg")
	check_eq(PeddlerState.sell(&"sunwheat", 2), &"ok", "sells wheat")
	check_eq(EconomyState.gleam, 2, "at half price (rounded down, at least 1)")
	check_eq(PeddlerState.sell(&"healing_herb", 5), &"none", "can't sell what you don't have")
	SimClock.advance_world(PeddlerState.STAY_SECONDS, 60.0)
	check(not PeddlerState.is_here(), "leaves after 45 minutes")
	var wait := PeddlerState.seconds_until_visit()
	check(wait >= 3.0 * 3600.0 - 60.0 and wait <= 6.0 * 3600.0, "back in 3-6 hours")


func test_upgrades_are_bought_with_gleam_any_time() -> void:
	EconomyState.gleam = 10
	check_eq(UpgradeState.buy(&"auto_feeder"), &"poor", "too poor")
	check(not UpgradeState.has(&"auto_feeder"), "not bought")
	EconomyState.gleam = 100
	check_eq(UpgradeState.buy(&"auto_feeder"), &"ok", "bought")
	check_eq(EconomyState.gleam, 100 - UpgradeState.price(&"auto_feeder"), "paid")
	check_eq(UpgradeState.buy(&"auto_feeder"), &"owned", "only once")
	check_eq(UpgradeState.buy(&"no_such_thing"), &"unknown", "unknown")


func test_a_bought_egg_waits_for_the_incubator() -> void:
	var first := EggState.ids()[0]
	var bought := EggState.add_egg(&"griffin", Enums.Origin.PEDDLER)
	check_eq(bought.state, Enums.EggState.STORED, "stored while the incubator is busy")
	SimClock.advance_world(EggState.hours_left(first) * 3600.0 + 1.0, 60.0)
	EggState.hatch(first)
	check_eq(bought.state, Enums.EggState.INCUBATING, "moves in when it's free")


func test_a_salamander_warms_the_incubator() -> void:
	var sal := CreatureState.get_creature(_hatch(&"salamander"))
	sal.traits.clear()
	check_near(EggState.incubation_rate(), EggState.SALAMANDER_WARMTH, "faster with a salamander awake")
	sal.activity = Enums.Activity.SLEEP
	check_near(EggState.incubation_rate(), 1.0, "not while it sleeps")


func test_the_economy_survives_a_save() -> void:
	TestUtil.hatch_starter()
	UpgradeState.grant(&"auto_feeder")
	HabitatState.fill_feeder()
	EconomyState.add_drop(3, 1, "")
	EconomyState.gleam = 77
	InventoryState.add(&"ember_pepper", 5)
	HabitatState.pond_fish = 2
	HabitatState.set_biome(0, &"volcano")
	var pepper := InventoryState.count(&"ember_pepper")
	var servings := HabitatState.feeder_servings()
	check(SaveManager.save_game(), "saved")
	SaveManager.reset_all()
	check(SaveManager.load_game(), "loaded")
	check_eq(EconomyState.gleam, 77, "gleam")
	check_eq(EconomyState.drops.size(), 1, "the drop")
	check_eq(InventoryState.count(&"ember_pepper"), pepper, "the pantry")
	check(UpgradeState.has(&"auto_feeder"), "the upgrade")
	check_eq(HabitatState.feeder_servings(), servings, "the feeder")
	check_eq(HabitatState.pond_fish, 2, "the pond")
	check_eq(HabitatState.biomes[0], &"volcano", "the biome")
