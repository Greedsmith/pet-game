extends Node
## Game meta (technical design §6): the master seed, id counters, first run.

signal first_run_completed

const STARTER_SPECIES: StringName = &"western_dragon"

var master_seed: int = 0
var id_counters: Dictionary[String, int] = {}
var first_run_done: bool = false
var starter_species: StringName = &""
var rng := RandomNumberGenerator.new()


func reset() -> void:
	master_seed = randi()
	rng.seed = master_seed
	id_counters.clear()
	first_run_done = false
	starter_species = &""


func seed_rng(seed_value: int) -> void:
	master_seed = seed_value
	rng.seed = seed_value


## "cr_000001", "eg_000002", ...
func next_id(prefix: String) -> String:
	var n: int = id_counters.get(prefix, 0) + 1
	id_counters[prefix] = n
	return "%s_%06d" % [prefix, n]


## A brand-new game: the starter egg goes straight into the incubator.
## (The first-launch setup screen, with a choice of starter, comes in M6.)
func start_first_run() -> void:
	starter_species = STARTER_SPECIES
	EggState.add_egg(STARTER_SPECIES, Enums.Origin.STARTER)
	first_run_done = true
	first_run_completed.emit()


func to_save() -> Dictionary:
	return {
		"master_seed": master_seed,
		# A string: JSON numbers are doubles and would round a 64-bit state.
		"rng_state": str(rng.state),
		"id_counters": id_counters.duplicate(),
		"first_run_done": first_run_done,
		"starter_species": String(starter_species),
	}


func from_save(d: Dictionary) -> void:
	master_seed = int(d.get("master_seed", 0))
	rng.seed = master_seed
	if d.has("rng_state"):
		rng.state = str(d["rng_state"]).to_int()
	id_counters.clear()
	var counters: Dictionary = d.get("id_counters", {})
	for key: Variant in counters:
		id_counters[str(key)] = int(counters[key])
	first_run_done = bool(d.get("first_run_done", false))
	starter_species = StringName(str(d.get("starter_species", "")))
