class_name TestUtil
extends RefCounted
## Shared helpers for tests: a fresh, deterministic game for every test.

const DEFAULT_SEED: int = 12345


## Resets every State autoload to a brand-new game (the starter egg in the
## incubator) with a fixed seed, and removes test save files.
static func fresh_game(seed_value: int = DEFAULT_SEED) -> void:
	SaveManager.delete_save()
	SimClock.set_speed(1.0)
	WorldState.pinned = 0  # daytime, whatever the real clock says
	SaveManager.new_game(seed_value)


## Hatches the starter egg and returns the new creature's id.
static func hatch_starter() -> String:
	var egg_id: String = EggState.ids()[0]
	SimClock.advance_world(EggState.hours_left(egg_id) * 3600.0 + 1.0, 60.0)
	return EggState.hatch(egg_id)


## Keeps every need of a creature at `value` (0..100).
static func set_needs(id: String, value: float) -> void:
	var c := CreatureState.get_creature(id)
	for need: StringName in Needs.ACTIVE:
		c.needs[need] = value
