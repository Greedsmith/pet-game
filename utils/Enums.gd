class_name Enums
extends RefCounted
## Shared enums. Saved as ints, so only ever append new values at the end.

enum Stage { EGG, BABY, CHILD, TEEN, ADULT, ELDER }
enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }
enum EggState { STORED, INCUBATING, CHILLED, READY }
enum Origin { STARTER, CLUTCH_MATE, FOUND, WILD, BRED, EVENT, PEDDLER, REBIRTH }
enum Status { ACTIVE, ENSHRINED, RELEASED, REBORN }
enum Location { STRIP, HALL, NEST }
## What a creature is doing (technical design §5.5). WORK comes with duties.
enum Activity { IDLE, EAT, SLEEP, PLAY, WORK, SULK, SICK, BATHE }

const STAGE_NAMES: Array[String] = ["Egg", "Baby", "Child", "Teen", "Adult", "Elder"]
const ACTIVITY_NAMES: Array[String] = ["Wandering", "Eating", "Asleep", "Playing", "Working", "Sulking", "Sick", "Bathing"]


static func stage_name(stage: int) -> String:
	return STAGE_NAMES[stage] if stage >= 0 and stage < STAGE_NAMES.size() else "?"


static func activity_name(activity: int) -> String:
	return ACTIVITY_NAMES[activity] if activity >= 0 and activity < ACTIVITY_NAMES.size() else "?"
