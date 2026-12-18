class_name Traits
extends RefCounted
## Personality traits (game design §9.3), pure data and helpers. Each creature
## gets one or two at hatch. A trait multiplies a few numbers (`factor`) or
## shifts a threshold (`bonus`); keys a trait doesn't list leave things as
## they are. All of it is easy to tune.

const ALL: Array[StringName] = [
	&"playful", &"lazy", &"gluttonous", &"shy", &"brave", &"curious",
	&"grumpy", &"affectionate", &"mischievous", &"proud", &"sleepy", &"neat",
]
## Pairs that never come together.
const OPPOSITES: Array[Array] = [
	[&"playful", &"lazy"],
	[&"shy", &"brave"],
	[&"grumpy", &"affectionate"],
	[&"neat", &"mischievous"],
]
const SECOND_TRAIT_CHANCE: float = 0.4

## Multipliers. drain_<need>: how fast that need falls. *_weight: how likely
## it picks that activity. *_happiness / bond_gain: what care gives.
## health_loss: how fast health falls while neglected. dirty_mood: happiness
## drain while cleanliness is below 40. crowd_mood: happiness drain with
## two or more others nearby. walk_speed: on the strip. gleam_drop: drop rate.
const FACTORS: Dictionary[StringName, Dictionary] = {
	&"playful": {&"drain_energy": 1.15, &"play_weight": 2.0, &"play_happiness": 1.5, &"walk_speed": 1.15},
	&"lazy": {&"drain_energy": 0.8, &"play_weight": 0.5, &"walk_speed": 0.7},
	&"gluttonous": {&"drain_hunger": 1.25, &"liked_food_happiness": 1.5},
	&"shy": {&"crowd_mood": 1.3},
	&"brave": {&"health_loss": 0.5},
	&"curious": {&"walk_speed": 1.25, &"gleam_drop": 1.15},
	&"grumpy": {&"drain_happiness": 1.2, &"pet_happiness": 0.5},
	&"affectionate": {&"pet_happiness": 1.5, &"bond_gain": 1.5},
	&"mischievous": {&"play_weight": 1.5, &"drain_cleanliness": 1.2},
	&"proud": {&"dirty_mood": 1.5},
	&"sleepy": {&"drain_energy": 1.2},
	&"neat": {&"drain_cleanliness": 0.7, &"bathe_weight": 1.5},
}
## Additions to thresholds (need points). sulk_below: Brave sulks later.
## day_sleep_below / night_sleep_below: naps sooner.
const BONUSES: Dictionary[StringName, Dictionary] = {
	&"brave": {&"sulk_below": -7.0},
	&"lazy": {&"day_sleep_below": 10.0},
	&"sleepy": {&"night_sleep_below": 20.0},
}
const DESCRIPTIONS: Dictionary[StringName, String] = {
	&"playful": "Loves to play; tires a little faster.",
	&"lazy": "Naps often and walks slowly; rarely plays.",
	&"gluttonous": "Always hungry; favourite food delights it.",
	&"shy": "Gets sad when it's crowded.",
	&"brave": "Shrugs off neglect and rarely sulks.",
	&"curious": "Wanders quickly and finds more Gleam.",
	&"grumpy": "Mood drops faster; petting helps less.",
	&"affectionate": "Petting helps more and builds bond faster.",
	&"mischievous": "Plays a lot and gets dirty quickly.",
	&"proud": "Hates being dirty.",
	&"sleepy": "Sleeps more, especially at night.",
	&"neat": "Stays clean longer and likes a bath.",
}


static func factor(traits: Array[StringName], key: StringName) -> float:
	var out := 1.0
	for t: StringName in traits:
		out *= float(FACTORS.get(t, {}).get(key, 1.0))
	return out


static func bonus(traits: Array[StringName], key: StringName) -> float:
	var out := 0.0
	for t: StringName in traits:
		out += float(BONUSES.get(t, {}).get(key, 0.0))
	return out


## One trait, and a second (not its opposite) 40% of the time.
static func roll(rng: RandomNumberGenerator) -> Array[StringName]:
	var out: Array[StringName] = [ALL[rng.randi_range(0, ALL.size() - 1)]]
	if rng.randf() < SECOND_TRAIT_CHANCE:
		var options: Array[StringName] = []
		for t: StringName in ALL:
			if t != out[0] and not are_opposites(t, out[0]):
				options.append(t)
		out.append(options[rng.randi_range(0, options.size() - 1)])
	return out


static func are_opposites(a: StringName, b: StringName) -> bool:
	for pair: Array in OPPOSITES:
		if (pair[0] == a and pair[1] == b) or (pair[0] == b and pair[1] == a):
			return true
	return false


static func display_name(t: StringName) -> String:
	return String(t).capitalize()
