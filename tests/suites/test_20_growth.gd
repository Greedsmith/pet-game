extends TestSuite
## Growth and need rules (game design §6, §9.1) and the clock that drives them.


func test_stage_hours_match_the_design_table() -> void:
	var u := Enums.Rarity.UNCOMMON
	check_near(Growth.stage_hours(Enums.Stage.EGG, u), 0.5, "egg incubation")
	check_near(Growth.stage_hours(Enums.Stage.BABY, u), 1.0, "baby")
	check_near(Growth.stage_hours(Enums.Stage.CHILD, u), 3.0, "child")
	check_near(Growth.stage_hours(Enums.Stage.TEEN, u), 6.0, "teen")
	check_near(Growth.stage_hours(Enums.Stage.ADULT, u), 100.0, "adult")
	check(is_inf(Growth.stage_hours(Enums.Stage.ELDER, u)), "elder is open-ended")
	check_near(Growth.hours_until(Enums.Stage.ADULT, u), 10.5, "cumulative to Adult")
	check_near(Growth.hours_until(Enums.Stage.ELDER, u), 110.5, "cumulative to Elder")
	check_near(Growth.hours_until(Enums.Stage.ADULT, Enums.Rarity.RARE), 15.75, "rarity scales every stage")


func test_care_multiplier_range() -> void:
	check_near(Growth.care_multiplier([100.0, 100.0]), 1.25, "thriving")
	check_near(Growth.care_multiplier([0.0, 0.0]), 0.5, "neglected")
	check_near(Growth.care_multiplier([100.0, 0.0]), 0.875, "average of the needs")
	check_near(Growth.care_multiplier([150.0, -20.0]), 0.875, "values are clamped")
	check_near(Growth.care_multiplier([]), 1.0, "no needs counts as fine")


func test_starving_and_sickness_halve_growth() -> void:
	var fed := Needs.fresh()
	fed[&"hunger"] = 1.0
	var starving := Needs.fresh()
	starving[&"hunger"] = 0.0
	var care := Growth.care_multiplier(Needs.values(starving))
	check_near(Growth.growth_rate(fed), Growth.care_multiplier(Needs.values(fed)), "no penalty above 0")
	check_near(Growth.growth_rate(starving), care * 0.5, "halved at Hunger 0")
	check_near(Growth.growth_rate(starving, 0.0, true), care * 0.25, "halved again while sick")
	check_near(Growth.growth_rate(fed, 100.0) - Growth.growth_rate(fed), Growth.BOND_BONUS, "a full bond adds 0.1")


func test_care_counts_every_need_but_energy() -> void:
	var needs := Needs.fresh()
	var before := Growth.growth_rate(needs)
	needs[&"energy"] = 0.0
	check_near(Growth.growth_rate(needs), before, "tiredness doesn't slow growth")
	needs[&"cleanliness"] = 0.0
	check(Growth.growth_rate(needs) < before, "dirt does")


func test_need_drain_times() -> void:
	var adult_hours := 100.0 / Needs.drain_rate(&"hunger", Enums.Stage.ADULT) / 3600.0
	check_near(adult_hours, 4.0, "an Adult's hunger lasts 4 h", 1e-6)
	var happy_hours := 100.0 / Needs.drain_rate(&"happiness", Enums.Stage.ADULT) / 3600.0
	check_near(happy_hours, 6.0, "an Adult's happiness lasts 6 h", 1e-6)
	var baby_hours := 100.0 / Needs.drain_rate(&"hunger", Enums.Stage.BABY) / 3600.0
	check_near(baby_hours, 4.0 * 0.8 / 1.5, "a Baby gets hungry 1.875x faster", 1e-6)
	var needs := Needs.fresh()
	Needs.drain(needs, Enums.Stage.ADULT, 10.0 * 3600.0)
	check_eq(needs[&"hunger"], 0.0, "needs stop at 0")


func test_sim_clock_ticks_and_drops_long_frames() -> void:
	SimClock.set_speed(1.0)
	var before := SimClock.sim_seconds
	check_eq(SimClock.feed_frame(0.6), 0, "no tick before a full second")
	check_eq(SimClock.feed_frame(0.6), 1, "one tick after 1.2 s")
	check_near(SimClock.sim_seconds - before, 1.0, "a tick is one second")
	check_eq(SimClock.feed_frame(30.0), 0, "a 30 s frame (sleep, debugger) is dropped")
	check_near(SimClock.dropped_seconds, 30.0, "and counted as dropped")
	SimClock.set_speed(2.0)
	check_eq(SimClock.feed_frame(1.0), 2, "2x speed doubles the ticks")


func test_sim_clock_caps_ticks_per_frame() -> void:
	SimClock.set_speed(3600.0)
	var before := SimClock.sim_seconds
	var ticks := SimClock.feed_frame(1.0)
	check_eq(ticks, SimClock.MAX_TICKS_PER_FRAME, "at most this many ticks a frame")
	check_near(SimClock.sim_seconds - before, 3600.0, "but no sim time is lost", 1e-3)
	SimClock.set_speed(1.0)


func test_clock_stays_put_when_paused() -> void:
	SimClock.paused = true
	var before := SimClock.sim_seconds
	SimClock._process(3.0)
	check_eq(SimClock.sim_seconds, before, "paused clock does not move")
