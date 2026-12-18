class_name ActivityAI
extends RefCounted
## What a creature does next (technical design §5.5), pure rules. Some states
## are forced by its needs (Sick, Sulk, falling asleep at 0 Energy); the rest
## are chosen every THINK_SECONDS of sim time while it's idle: a nap when
## tired (sooner at night), a snack at the feeder, a dip in the pond, or a
## game with a friend. Each pick has a little randomness and trait weights.
##
## `options` says what's around: {feeder: bool, pond: bool, friend: bool,
## water_lover: bool}. The view only animates; walking isn't a sim state.

const THINK_SECONDS: float = 10.0
const SULK_BELOW: float = 15.0
const SULK_UNTIL: float = 30.0
## Naps start below this Energy by day, and below NIGHT_SLEEP_BELOW at night.
const DAY_SLEEP_BELOW: float = 20.0
const NIGHT_SLEEP_BELOW: float = 60.0
## Elders sleep more.
const ELDER_SLEEP_BONUS: float = 15.0
## Awake again at this Energy (at night they sleep until full).
const DAY_WAKE_AT: float = 95.0
const NIGHT_WAKE_AT: float = 100.0
const EAT_BELOW: float = 40.0
## Long enough to walk to the feeder and eat (the meal itself counts at once).
const EAT_SECONDS: float = 45.0
const BATHE_BELOW: float = 35.0
const WATER_BATHE_BELOW: float = 60.0
const PLAY_ENERGY_MIN: float = 30.0
const PLAY_HAPPY_BELOW: float = 90.0
## Chance per think to start a game with a friend (× trait weights).
const PLAY_CHANCE: float = 0.12
const PLAY_SECONDS := Vector2(30.0, 60.0)
## Happiness per sim second while playing, and Cleanliness while bathing.
const PLAY_HAPPINESS_RATE: float = 0.4
const BATHE_RATE: float = 2.5
## A bath lasts this long; the first BATHE_WALK seconds are the walk to the
## pond, so the water only counts after that.
const BATHE_SECONDS: float = 90.0
const BATHE_WALK: float = 30.0


## A state its needs force on it, or -1. Ongoing forced states (Sick, Sulk)
## are kept until their end condition (see should_end).
static func forced(c: CreatureInstance) -> int:
	if c.sick:
		return Enums.Activity.SICK
	if c.needs.get(&"energy", 100.0) <= 0.0:
		return Enums.Activity.SLEEP
	if c.needs.get(&"happiness", 100.0) < sulk_below(c):
		return Enums.Activity.SULK
	return -1


static func sulk_below(c: CreatureInstance) -> float:
	return SULK_BELOW + Traits.bonus(c.traits, &"sulk_below")


static func sleep_below(c: CreatureInstance, night: bool) -> float:
	var below := NIGHT_SLEEP_BELOW + Traits.bonus(c.traits, &"night_sleep_below") if night else DAY_SLEEP_BELOW + Traits.bonus(c.traits, &"day_sleep_below")
	if c.stage == Enums.Stage.ELDER:
		below += ELDER_SLEEP_BONUS
	return below


## True when the current activity is over.
static func should_end(c: CreatureInstance, now: float, night: bool) -> bool:
	match c.activity:
		Enums.Activity.SLEEP:
			return c.needs.get(&"energy", 0.0) >= (NIGHT_WAKE_AT if night else DAY_WAKE_AT) - 0.001
		Enums.Activity.SICK:
			return not c.sick
		Enums.Activity.SULK:
			return c.needs.get(&"happiness", 0.0) >= SULK_UNTIL
		Enums.Activity.BATHE:
			return c.needs.get(&"cleanliness", 0.0) >= 100.0 or now >= c.activity_until
		Enums.Activity.EAT, Enums.Activity.PLAY:
			return now >= c.activity_until
	return false


## Picks an idle creature's next activity: {activity, seconds}. Seconds is 0
## for states that end on a need (sleep, bathing ends early when clean).
static func choose(c: CreatureInstance, night: bool, options: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var needs := c.needs
	if needs.get(&"energy", 100.0) < sleep_below(c, night):
		return {"activity": Enums.Activity.SLEEP, "seconds": 0.0}
	if options.get("feeder", false) and needs.get(&"hunger", 100.0) < EAT_BELOW:
		return {"activity": Enums.Activity.EAT, "seconds": EAT_SECONDS}
	var bathe_below := WATER_BATHE_BELOW if options.get("water_lover", false) else BATHE_BELOW
	if options.get("pond", false) and needs.get(&"cleanliness", 100.0) < bathe_below:
		if rng.randf() < 0.5 * Traits.factor(c.traits, &"bathe_weight"):
			return {"activity": Enums.Activity.BATHE, "seconds": BATHE_SECONDS}
	if options.get("friend", false) and needs.get(&"energy", 0.0) >= PLAY_ENERGY_MIN and needs.get(&"happiness", 100.0) < PLAY_HAPPY_BELOW:
		var chance := PLAY_CHANCE * Traits.factor(c.traits, &"play_weight")
		if c.stage <= Enums.Stage.CHILD:
			chance *= 1.5  # the young play most
		if rng.randf() < chance:
			return {"activity": Enums.Activity.PLAY, "seconds": rng.randf_range(PLAY_SECONDS.x, PLAY_SECONDS.y)}
	return {"activity": Enums.Activity.IDLE, "seconds": 0.0}
