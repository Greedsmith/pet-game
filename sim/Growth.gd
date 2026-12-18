class_name Growth
extends RefCounted
## Growth rules (game design §6), pure functions. All times are sim time, so
## the speed setting is already in them (SimClock).

## Growth hours each stage needs for an Uncommon species. Elder is open-ended.
const STAGE_HOURS: Dictionary[int, float] = {
	Enums.Stage.EGG: 0.5,
	Enums.Stage.BABY: 1.0,
	Enums.Stage.CHILD: 3.0,
	Enums.Stage.TEEN: 6.0,
	Enums.Stage.ADULT: 100.0,
}
const RARITY_SCALE: Dictionary[int, float] = {
	Enums.Rarity.COMMON: 0.75,
	Enums.Rarity.UNCOMMON: 1.0,
	Enums.Rarity.RARE: 1.5,
	Enums.Rarity.EPIC: 2.0,
	Enums.Rarity.LEGENDARY: 3.0,
}
const CARE_MIN: float = 0.5
const CARE_MAX: float = 1.25


## Growth hours `stage` needs before the next stage; INF for Elder.
static func stage_hours(stage: int, rarity: int) -> float:
	if not STAGE_HOURS.has(stage):
		return INF
	return STAGE_HOURS[stage] * RARITY_SCALE.get(rarity, 1.0)


## Total growth hours from a fresh egg to the start of `stage`.
static func hours_until(stage: int, rarity: int) -> float:
	var total := 0.0
	for s: int in range(Enums.Stage.EGG, stage):
		total += stage_hours(s, rarity)
	return total


## 0.5 (neglected) .. 1.25 (thriving), straight from the average of the needs
## that count at this stage (0..100 each). An empty list counts as fine (1.0).
static func care_multiplier(need_values: Array[float]) -> float:
	if need_values.is_empty():
		return 1.0
	var total := 0.0
	for v: float in need_values:
		total += clampf(v, 0.0, 100.0)
	return lerpf(CARE_MIN, CARE_MAX, total / need_values.size() / 100.0)


## How fast a creature grows right now: the care multiplier from its needs,
## halved while it starves.
static func growth_rate(needs: Dictionary[StringName, float]) -> float:
	return care_multiplier(Needs.values(needs)) * Needs.growth_penalty(needs)


## Growth hours earned in `sim_seconds` at this care multiplier.
static func earned(sim_seconds: float, care: float) -> float:
	return sim_seconds / 3600.0 * care


static func next_stage(stage: int) -> int:
	return mini(stage + 1, Enums.Stage.ELDER)
