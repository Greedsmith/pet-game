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
## A full bond (100) adds this to the care multiplier (game design §9.1).
const BOND_BONUS: float = 0.1
## However hungry, sick and neglected, a creature still grows at least this
## fast (the starving and sick halvings stack on the 0.5 care minimum).
const MIN_RATE: float = 0.25
## Elders' teaching aura: the young near an elder grow this much faster.
const TEACHING_AURA: float = 1.15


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


## How fast a creature grows right now: the care multiplier from its needs
## plus the bond bonus, halved while it starves and halved while it's sick.
static func growth_rate(needs: Dictionary[StringName, float], bond: float = 0.0, sick: bool = false) -> float:
	var care := care_multiplier(Needs.values(needs)) + BOND_BONUS * clampf(bond, 0.0, 100.0) / 100.0
	return maxf(MIN_RATE, care * Needs.growth_penalty(needs, sick))


## Growth hours earned in `sim_seconds` at this care multiplier.
static func earned(sim_seconds: float, care: float) -> float:
	return sim_seconds / 3600.0 * care


static func next_stage(stage: int) -> int:
	return mini(stage + 1, Enums.Stage.ELDER)
