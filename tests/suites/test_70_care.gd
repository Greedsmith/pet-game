extends TestSuite
## Core care (game design §6, §9): personalities, energy and sleep, play,
## cleaning, health and sickness, sulking, elders and bond.


func test_traits_roll_one_or_two_and_never_opposites() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seconds := 0
	var bad := 0
	for i: int in 2000:
		var traits := Traits.roll(rng)
		if traits.size() == 2:
			seconds += 1
			if Traits.are_opposites(traits[0], traits[1]) or traits[0] == traits[1]:
				bad += 1
	check_eq(bad, 0, "no opposite or repeated pairs")
	check(seconds > 650 and seconds < 950, "about 40%% get a second trait (%d of 2000)" % seconds)
	check_near(Traits.factor([&"neat"] as Array[StringName], &"drain_cleanliness"), 0.7, "Neat stays clean longer")
	check_near(Traits.factor([&"neat", &"brave"] as Array[StringName], &"drain_cleanliness"), 0.7, "unlisted keys change nothing")
	check_near(Traits.bonus([&"brave"] as Array[StringName], &"sulk_below"), -7.0, "Brave sulks later")


func test_newborns_have_a_personality() -> void:
	var c := CreatureState.get_creature(TestUtil.hatch_starter())
	check(c.traits.size() >= 1 and c.traits.size() <= 2, "one or two traits")
	check_eq(c.activity, Enums.Activity.IDLE, "starts out idle")
	for need: StringName in Needs.ACTIVE:
		check(c.needs.has(need), "has %s" % need)


func test_a_tired_creature_naps_and_wakes_rested() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.traits.clear()
	c.needs[&"energy"] = 21.0
	SimClock.advance_world(30.0)
	check_eq(c.activity, Enums.Activity.IDLE, "not yet tired enough")
	c.needs[&"energy"] = 15.0
	SimClock.advance_world(ActivityAI.THINK_SECONDS + 1.0)
	check_eq(c.activity, Enums.Activity.SLEEP, "naps below 20 by day")
	var hunger: float = c.needs[&"hunger"]
	SimClock.advance_world(1.0 * 3600.0, 60.0)
	check(c.needs[&"energy"] > 75.0, "sleep restores energy (%.0f after an hour)" % c.needs[&"energy"])
	check(hunger - c.needs[&"hunger"] < 30.0, "hunger falls slowly while asleep")
	SimClock.advance_world(1.0 * 3600.0, 60.0)
	check(c.activity != Enums.Activity.SLEEP, "awake again when rested")


func test_nights_bring_earlier_bedtimes() -> void:
	var c := CreatureState.get_creature(TestUtil.hatch_starter())
	c.traits.clear()
	c.needs[&"energy"] = 50.0
	SimClock.advance_world(ActivityAI.THINK_SECONDS + 1.0)
	check(c.activity != Enums.Activity.SLEEP, "awake by day at 50")
	WorldState.pinned = 1
	SimClock.advance_world(ActivityAI.THINK_SECONDS + 1.0)
	check_eq(c.activity, Enums.Activity.SLEEP, "asleep at night at 50")
	WorldState.pinned = 0


func test_zero_energy_falls_asleep_where_it_stands() -> void:
	var c := CreatureState.get_creature(TestUtil.hatch_starter())
	c.needs[&"energy"] = 0.0
	SimClock.advance_world(1.0)
	check_eq(c.activity, Enums.Activity.SLEEP, "asleep at once")


func test_feeding_wakes_but_petting_doesnt() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.needs[&"energy"] = 0.0
	SimClock.advance_world(1.0)
	check(CreatureState.pet(id), "pet counts")
	check_eq(c.activity, Enums.Activity.SLEEP, "still asleep")
	c.needs[&"hunger"] = 30.0
	check_eq(CreatureState.feed(id, &"pond_fish"), &"ok", "eats")
	check_eq(c.activity, Enums.Activity.IDLE, "woke up to eat")


func test_playing() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.traits.clear()
	c.needs[&"happiness"] = 40.0
	c.needs[&"energy"] = 60.0
	check_eq(CreatureState.play(id), &"ok", "plays")
	check_near(c.needs[&"happiness"], 55.0, "happier")
	check_near(c.needs[&"energy"], 52.0, "a little tired")
	check_eq(c.activity, Enums.Activity.PLAY, "playing now")
	check_eq(CreatureState.play(id), &"again", "not again right away")
	SimClock.advance_world(CreatureState.PLAY_COOLDOWN)
	c.needs[&"energy"] = 5.0
	check_eq(CreatureState.play(id), &"tired", "too tired")


func test_cleaning() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	check_eq(CreatureState.clean(id), &"clean", "already clean at first")
	c.needs[&"cleanliness"] = 30.0
	check_eq(CreatureState.clean(id), &"ok", "brushed")
	check_near(c.needs[&"cleanliness"], 70.0, "+40")
	var adult_hours := 100.0 / Needs.drain_rate(&"cleanliness", Enums.Stage.ADULT) / 3600.0
	check_near(adult_hours, 8.0, "an Adult stays clean for 8 h", 1e-6)


func test_friends_play_together() -> void:
	var first := TestUtil.hatch_starter()
	var egg := EggState.add_egg(&"western_dragon", Enums.Origin.FOUND)
	SimClock.advance_world(EggState.hours_left(egg.id) * 3600.0 + 1.0, 60.0)
	var second := EggState.hatch(egg.id)
	var games: Array[String] = []
	CreatureState.activity_changed.connect(func(id: String, a: int) -> void:
		if a == Enums.Activity.PLAY and CreatureState.get_creature(id).play_partner != "":
			games.append(id))
	for i: int in 360:
		TestUtil.set_needs(first, 70.0)
		TestUtil.set_needs(second, 70.0)
		SimClock.advance_world(10.0)
	check(games.size() >= 2, "they played together (%d times in an hour)" % (games.size() / 2))
	check(first in games and second in games, "both joined in")


func test_neglect_makes_it_sick_and_care_heals_it() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.traits.clear()
	c.needs[&"hunger"] = 0.0
	SimClock.advance_world(3599.0, 60.0)
	check_near(c.needs[&"health"], 100.0, "health holds for the first hour at 0 hunger", 0.01)
	var sick_events := watch(CreatureState.sickness_changed)
	SimClock.advance_world(6.0 * 3600.0, 60.0)
	check(c.sick, "sick after hours of hunger (health %.0f)" % c.needs[&"health"])
	check_eq(c.activity, Enums.Activity.SICK, "resting")
	check(sick_events.size() >= 1, "signalled")
	check(Growth.growth_rate(c.needs, c.bond, c.sick) < Growth.growth_rate(c.needs, c.bond, false), "grows slower while sick")
	check_eq(CreatureState.feed(id, &"healing_herb"), &"ok", "takes medicine")
	c.needs[&"hunger"] = 90.0
	SimClock.advance_world(2.0 * 3600.0, 60.0)
	check(not c.sick, "well again (health %.0f)" % c.needs[&"health"])
	check(c.activity != Enums.Activity.SICK, "up and about")
	c.needs[&"health"] = 100.0
	check_eq(CreatureState.feed(id, &"healing_herb"), &"well", "no medicine when healthy")


func test_sulking_starts_low_and_ends_at_thirty() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.traits.clear()
	c.needs[&"happiness"] = 10.0
	SimClock.advance_world(1.0)
	check_eq(c.activity, Enums.Activity.SULK, "sulks below 15")
	c.needs[&"happiness"] = 20.0
	SimClock.advance_world(1.0)
	check_eq(c.activity, Enums.Activity.SULK, "still sulking at 20")
	CreatureState.pet(id)
	SimClock.advance_world(1.0)
	check(c.activity != Enums.Activity.SULK, "cheered up at 30+")


func test_adults_become_elders_and_teach_the_young() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.stage = Enums.Stage.ADULT
	c.growth = Growth.stage_hours(Enums.Stage.ADULT, Enums.Rarity.UNCOMMON) - 0.01
	TestUtil.set_needs(id, 80.0)
	SimClock.advance_world(120.0, 60.0)
	check_eq(c.stage, Enums.Stage.ELDER, "Elder after 100 adult hours")
	var egg := EggState.add_egg(&"western_dragon", Enums.Origin.FOUND)
	SimClock.advance_world(EggState.hours_left(egg.id) * 3600.0 + 1.0, 60.0)
	var young := EggState.hatch(egg.id)
	var y := CreatureState.get_creature(young)
	check_near(CreatureState.growth_rate_of(young), Growth.growth_rate(y.needs, y.bond, y.sick) * Growth.TEACHING_AURA, "the young grow 15% faster near an elder")


func test_bond_fades_slowly() -> void:
	var id := TestUtil.hatch_starter()
	var c := CreatureState.get_creature(id)
	c.bond = 50.0
	SimClock.advance_world(12.0 * 3600.0, 60.0)
	check_near(c.bond, 49.0, "one point per 12 h of play", 0.01)
