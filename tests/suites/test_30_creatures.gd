extends TestSuite
## The vertical slice: the starter egg hatches, the dragon eats, gets petted
## and grows to Adult in about ten hours of play.


func test_new_game_puts_the_starter_egg_in_the_incubator() -> void:
	check_eq(EggState.eggs.size(), 1, "one egg")
	var egg := EggState.get_egg(EggState.ids()[0])
	check_eq(egg.species_id, &"western_dragon", "a Western Dragon egg")
	check_eq(egg.state, Enums.EggState.INCUBATING, "already incubating")
	check_eq(egg.incubator_index, 0, "in the first incubator")
	check_eq(CreatureState.creatures.size(), 0, "no creatures yet")
	check(GameState.first_run_done, "first run done")


func test_egg_needs_a_click_to_hatch() -> void:
	var egg_id: String = EggState.ids()[0]
	check_eq(EggState.hatch(egg_id), "", "can't hatch while incubating")
	SimClock.advance_world(29.0 * 60.0, 60.0)
	check_eq(EggState.get_egg(egg_id).state, Enums.EggState.INCUBATING, "not ready after 29 min")
	SimClock.advance_world(61.0, 60.0)
	check_eq(EggState.get_egg(egg_id).state, Enums.EggState.READY, "ready after 30 min")
	SimClock.advance_world(3600.0, 60.0)
	check_eq(EggState.get_egg(egg_id).state, Enums.EggState.READY, "waits for the click (no auto-hatch)")
	var creature_id := EggState.hatch(egg_id)
	check(creature_id != "", "hatched")
	check(EggState.get_egg(egg_id) == null, "the egg is gone")
	var c := CreatureState.get_creature(creature_id)
	check_eq(c.stage, Enums.Stage.BABY, "a Baby")
	check_eq(c.species_id, &"western_dragon", "species carried over")
	check(c.name != "", "has a suggested name")


func test_auto_hatch_option() -> void:
	EggState.auto_hatch = true
	var egg_id: String = EggState.ids()[0]
	SimClock.advance_world(30.0 * 60.0, 60.0)
	check_eq(EggState.get_egg(egg_id).state, Enums.EggState.READY, "ready first (one tick to show it)")
	SimClock.advance_world(1.0)
	check(EggState.get_egg(egg_id) == null, "then hatches by itself")
	check_eq(CreatureState.creatures.size(), 1, "into a creature")
	EggState.auto_hatch = false


func test_feeding() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.needs[&"hunger"] = 20.0
	c.needs[&"happiness"] = 50.0
	check_eq(CreatureState.best_food_for(id), &"pond_fish", "a dragon picks fish")
	check_eq(CreatureState.feed(id, &"pond_fish"), &"ok", "eats")
	check_near(c.needs[&"hunger"], 60.0, "fish restores 40 hunger")
	check_near(c.needs[&"happiness"], 58.0, "liked food adds happiness")
	check_eq(CreatureState.feed(id, &"sunwheat"), &"ok", "eats grain too")
	check_near(c.needs[&"happiness"], 58.0, "but grain isn't liked")
	c.needs[&"hunger"] = 96.0
	check_eq(CreatureState.feed(id, &"pond_fish"), &"full", "turns food down when full")
	check_eq(CreatureState.feed(id, &"no_such_food"), &"unknown", "unknown food")


func test_petting_has_a_cooldown() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.traits.clear()  # an Affectionate or Grumpy one feels it more or less
	c.needs[&"happiness"] = 50.0
	check(CreatureState.pet(id), "first pet counts")
	check_near(c.needs[&"happiness"], 62.0, "adds happiness")
	check(not CreatureState.pet(id), "a second pet right away doesn't")
	SimClock.advance_world(CreatureState.PET_COOLDOWN)
	check(CreatureState.pet(id), "counts again after the cooldown")
	check(c.bond > 0.0, "petting builds bond")


func test_well_kept_dragon_reaches_adult_in_about_ten_hours() -> void:
	var id := TestUtil.hatch_starter()
	var stages: Array[int] = []
	CreatureState.stage_changed.connect(func(_c: String, _f: int, to: int) -> void: stages.append(to))
	var hours := 0.0
	var c := CreatureState.get_creature(id)
	while c.stage < Enums.Stage.ADULT and hours < 30.0:
		TestUtil.set_needs(id, 80.0)
		SimClock.advance_world(600.0, 60.0)
		hours += 600.0 / 3600.0
	check_eq(stages, [Enums.Stage.CHILD, Enums.Stage.TEEN, Enums.Stage.ADULT] as Array[int], "every stage in order")
	# 10 growth hours at the care multiplier for needs around 75-80%.
	check(hours >= 8.5 and hours <= 10.5, "Adult after %.1f h of play (expected ~9)" % hours)
	check_eq(c.care_history.size(), 3, "a care record per finished stage")


func test_neglected_dragon_still_grows_but_slower() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	SimClock.advance_world(10.0 * 3600.0, 60.0)
	check_eq(c.needs[&"hunger"], 0.0, "starving")
	check(c.stage >= Enums.Stage.CHILD and c.stage < Enums.Stage.ADULT, "10 h of neglect: still growing, but no Adult (%s)" % Enums.stage_name(c.stage))
	check(c.sick, "neglect made it sick")
	check_eq(c.status, Enums.Status.ACTIVE, "never harmed for good (Q17)")
	var stage := c.stage
	var growth := c.growth
	SimClock.advance_world(10.0 * 3600.0, 60.0)
	check(c.stage > stage or c.growth > growth, "still growing while sick")
	# Care again: food and a brush, and it gets well by itself.
	for i: int in 24:
		c.needs[&"hunger"] = 90.0
		c.needs[&"cleanliness"] = 90.0
		SimClock.advance_world(600.0, 60.0)
	check(not c.sick, "well again after 4 h of care (health %.0f)" % c.needs[&"health"])


func test_names_and_ids() -> void:
	var id := TestUtil.hatch_starter()
	check_eq(id, "cr_000001", "creature ids count up")
	check(CreatureState.rename(id, "  Ember the Second of the Very Long Name Line  "), "rename")
	check_eq(CreatureState.get_creature(id).name.length(), CreatureState.MAX_NAME_LENGTH, "names are trimmed and capped")
	check(not CreatureState.rename(id, "   "), "empty names are refused")
	var egg := EggState.add_egg(&"western_dragon", Enums.Origin.FOUND)
	check_eq(egg.id, "eg_000002", "egg ids count up too")
