class_name Needs
extends RefCounted
## Need rules (game design §9.1), pure functions. Every need runs 0..100 and
## never drops below 0. Neglect slows growth and lowers mood; it never harms
## a creature for good: health only makes it sick, and sickness heals.
##
## Hunger, Happiness and Cleanliness fall over time. Energy falls while
## awake and comes back with sleep. Health is derived: it falls once Hunger
## has been at 0 for an hour or Cleanliness for two, and recovers otherwise.

const ACTIVE: Array[StringName] = [&"hunger", &"happiness", &"energy", &"cleanliness", &"health"]
## The needs the care multiplier averages. Energy isn't one: sleep is
## automatic, so a tired creature isn't a neglected one.
const CARE: Array[StringName] = [&"hunger", &"happiness", &"cleanliness", &"health"]
## Hours from 100 to 0 for an Adult (game design §9.1; Energy: while awake
## and idle). Other stages drain faster or slower by their decay multiplier
## relative to the Adult's ×0.8: a Baby (×1.5) gets hungry in ~2.1 h.
const DRAIN_HOURS: Dictionary[StringName, float] = {
	&"hunger": 4.0,
	&"happiness": 6.0,
	&"energy": 6.0,
	&"cleanliness": 8.0,
}
const STAGE_DECAY: Dictionary[int, float] = {
	Enums.Stage.BABY: 1.5,
	Enums.Stage.CHILD: 1.2,
	Enums.Stage.TEEN: 1.0,
	Enums.Stage.ADULT: 0.8,
	Enums.Stage.ELDER: 0.7,
}
const START_VALUES: Dictionary[StringName, float] = {
	&"hunger": 80.0,
	&"happiness": 80.0,
	&"energy": 100.0,
	&"cleanliness": 100.0,
	&"health": 100.0,
}
## How each activity scales the drain (missing = 1). Sleeping creatures get
## hungry and dirty slowly; playing ones quickly.
const ACTIVITY_DRAIN: Dictionary[int, Dictionary] = {
	Enums.Activity.SLEEP: {&"hunger": 0.5, &"happiness": 0.25, &"cleanliness": 0.5, &"energy": 0.0},
	Enums.Activity.PLAY: {&"hunger": 1.25, &"happiness": 0.0, &"cleanliness": 1.5, &"energy": 2.5},
	Enums.Activity.EAT: {&"hunger": 0.0},
	Enums.Activity.BATHE: {&"cleanliness": 0.0},
	Enums.Activity.SICK: {&"energy": 0.0},
}
## Hours of sleep from 0 to full Energy (resting while sick: twice as long).
const SLEEP_HOURS: float = 1.5
## Growth factors on top of the care multiplier.
const STARVING_GROWTH: float = 0.5
const SICK_GROWTH: float = 0.5
## Health falls once Hunger has been at 0 this long, or Cleanliness this long.
const HUNGER_HARM_AFTER: float = 3600.0
const DIRT_HARM_AFTER: float = 7200.0
## Hours for Health to fall from 100 to 0 with one cause (two: twice as fast),
## and to recover from 0 to 100 (twice as fast while asleep or resting).
const HEALTH_LOSS_HOURS: float = 8.0
const HEALTH_RECOVER_HOURS: float = 10.0
## Sick below this health; well again at CURED_AT (game design §5.5).
const SICK_BELOW: float = 30.0
const CURED_AT: float = 50.0
## Happiness falls this much faster while Cleanliness is at 0.
const DIRTY_MOOD: float = 1.5


static func fresh() -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	for need: StringName in ACTIVE:
		out[need] = START_VALUES[need]
	return out


## Points lost per sim second at this stage, before any multipliers.
static func drain_rate(need: StringName, stage: int) -> float:
	if not DRAIN_HOURS.has(need):
		return 0.0
	var relative: float = STAGE_DECAY.get(stage, 1.0) / STAGE_DECAY[Enums.Stage.ADULT]
	return 100.0 / (DRAIN_HOURS[need] * 3600.0) * relative


## Drains every draining need in place. `factors` scales single needs
## (traits, activity, mood); missing needs drain at the normal rate.
static func drain(needs: Dictionary[StringName, float], stage: int, sim_seconds: float, factors: Dictionary = {}) -> void:
	for need: StringName in DRAIN_HOURS:
		var rate := drain_rate(need, stage) * float(factors.get(need, 1.0))
		needs[need] = maxf(0.0, needs.get(need, START_VALUES[need]) - rate * sim_seconds)


## The activity's drain factors (see ACTIVITY_DRAIN).
static func activity_factors(activity: int) -> Dictionary:
	return ACTIVITY_DRAIN.get(activity, {})


## Energy points gained per sim second while asleep (or resting while sick).
static func sleep_rate(sick: bool) -> float:
	return 100.0 / (SLEEP_HOURS * 3600.0) * (0.5 if sick else 1.0)


## Health points per sim second (negative while neglected): it falls once a
## need has been at 0 long enough, holds while one is at 0, and recovers
## otherwise (twice as fast at rest). `loss_factor` comes from traits.
static func health_rate(hunger_zero_seconds: float, dirt_zero_seconds: float, resting: bool, loss_factor: float = 1.0) -> float:
	var causes := 0
	if hunger_zero_seconds >= HUNGER_HARM_AFTER:
		causes += 1
	if dirt_zero_seconds >= DIRT_HARM_AFTER:
		causes += 1
	if causes > 0:
		return -100.0 / (HEALTH_LOSS_HOURS * 3600.0) * causes * loss_factor
	if hunger_zero_seconds > 0.0 or dirt_zero_seconds > 0.0:
		return 0.0
	return 100.0 / (HEALTH_RECOVER_HOURS * 3600.0) * (2.0 if resting else 1.0)


## Growth factor from hunger and sickness: ×0.5 while starving, ×0.5 sick.
static func growth_penalty(needs: Dictionary[StringName, float], sick: bool = false) -> float:
	var out := STARVING_GROWTH if needs.get(&"hunger", 1.0) <= 0.0 else 1.0
	return out * (SICK_GROWTH if sick else 1.0)


## The values the care multiplier averages (see CARE).
static func values(needs: Dictionary[StringName, float]) -> Array[float]:
	var out: Array[float] = []
	for need: StringName in CARE:
		out.append(needs.get(need, START_VALUES[need]))
	return out
