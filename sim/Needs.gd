class_name Needs
extends RefCounted
## Need rules (game design §9.1), pure functions. M1 has Hunger and Happiness.
## Every need runs 0..100 and never drops below 0; neglect slows growth (via
## the care multiplier) but never harms a creature.

const ACTIVE: Array[StringName] = [&"hunger", &"happiness"]
## Hours from 100 to 0 for an Adult (game design §9.1). Other stages drain
## faster or slower by their decay multiplier relative to the Adult's ×0.8:
## a Baby (×1.5) gets hungry in ~2.1 h, a Teen (×1.0) in 3.2 h.
const DRAIN_HOURS: Dictionary[StringName, float] = {
	&"hunger": 4.0,
	&"happiness": 6.0,
}
const STAGE_DECAY: Dictionary[int, float] = {
	Enums.Stage.BABY: 1.5,
	Enums.Stage.CHILD: 1.2,
	Enums.Stage.TEEN: 1.0,
	Enums.Stage.ADULT: 0.8,
	Enums.Stage.ELDER: 0.7,
}
const START_VALUE: float = 80.0
## Growth factor while Hunger is at 0, on top of the care multiplier.
const STARVING_GROWTH: float = 0.5


static func fresh() -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	for need: StringName in ACTIVE:
		out[need] = START_VALUE
	return out


## Points lost per sim second.
static func drain_rate(need: StringName, stage: int) -> float:
	var relative: float = STAGE_DECAY.get(stage, 1.0) / STAGE_DECAY[Enums.Stage.ADULT]
	return 100.0 / (DRAIN_HOURS.get(need, 4.0) * 3600.0) * relative


## Drains every active need in place.
static func drain(needs: Dictionary[StringName, float], stage: int, sim_seconds: float) -> void:
	for need: StringName in ACTIVE:
		needs[need] = maxf(0.0, needs.get(need, START_VALUE) - drain_rate(need, stage) * sim_seconds)


## 0.5 while starving (Hunger at 0), otherwise 1.0.
static func growth_penalty(needs: Dictionary[StringName, float]) -> float:
	return STARVING_GROWTH if needs.get(&"hunger", START_VALUE) <= 0.0 else 1.0


static func values(needs: Dictionary[StringName, float]) -> Array[float]:
	var out: Array[float] = []
	for need: StringName in ACTIVE:
		out.append(needs.get(need, 0.0))
	return out
