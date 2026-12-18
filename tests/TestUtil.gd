class_name TestUtil
extends RefCounted
## Shared helpers for tests: a fresh, deterministic game for every test.

const DEFAULT_SEED: int = 12345


## Resets every State autoload to a brand-new game and seeds every RNG.
## M0 has no game state yet; M1 fills this in (SaveManager.new_game(), seeds).
static func fresh_game(_seed_value: int = DEFAULT_SEED) -> void:
	pass
