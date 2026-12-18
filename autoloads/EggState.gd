extends Node
## Eggs and incubators (technical design §5.5, "Egg incubation"). One
## incubator for now; the incubator keeps its egg warm (chilling isn't used
## yet), and an egg can never be lost. Eggs you buy wait in storage and move
## into the incubator by themselves when it's free. An awake Salamander on
## the strip warms the incubator: eggs hatch 25% faster.

signal egg_added(id: String)
signal egg_changed(id: String)
signal egg_ready(id: String)
signal egg_hatched(egg_id: String, creature_id: String)

const ROUNDING_HOURS: float = 1e-9
const SALAMANDER_WARMTH: float = 1.25

var eggs: Dictionary[String, EggInstance] = {}
var incubators: int = 1
## Q16: hatching is a click by default; auto-hatch is an option. Until the
## settings screen exists (M7) it is switched on with `-- --auto-hatch`.
var auto_hatch: bool = false


func _ready() -> void:
	auto_hatch = CmdArgs.parse(OS.get_cmdline_user_args()).has("auto-hatch")


func reset() -> void:
	eggs.clear()
	incubators = 1


func get_egg(id: String) -> EggInstance:
	return eggs.get(id, null)


func ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(eggs.keys())
	out.sort()
	return out


func add_egg(species_id: StringName, origin: int) -> EggInstance:
	var e := EggInstance.new()
	e.id = GameState.next_id("eg")
	e.species_id = species_id
	e.origin = origin
	var species := ContentDB.get_species(species_id)
	e.needed_hours = Growth.stage_hours(Enums.Stage.EGG, species.rarity if species != null else Enums.Rarity.UNCOMMON)
	e.laid_at_unix = Time.get_unix_time_from_system()
	eggs[e.id] = e
	egg_added.emit(e.id)
	incubate(e.id)
	return e


## Puts a stored egg into a free incubator. False if none is free.
func incubate(id: String) -> bool:
	var e := get_egg(id)
	if e == null or e.state != Enums.EggState.STORED:
		return false
	for index: int in incubators:
		if egg_in_incubator(index) == null:
			e.incubator_index = index
			e.state = Enums.EggState.INCUBATING
			egg_changed.emit(id)
			return true
	return false


func egg_in_incubator(index: int) -> EggInstance:
	for e: EggInstance in eggs.values():
		if e.incubator_index == index and e.state != Enums.EggState.STORED:
			return e
	return null


func advance(dt: float) -> void:
	var to_hatch: Array[String] = []
	var rate := incubation_rate()
	for e: EggInstance in eggs.values():
		if e.state == Enums.EggState.READY and auto_hatch:
			to_hatch.append(e.id)
		if e.state != Enums.EggState.INCUBATING:
			continue
		e.progress_hours = minf(e.needed_hours, e.progress_hours + dt / 3600.0 * rate)
		# Tolerates float rounding: 30 one-minute ticks sum to just under 0.5 h.
		if e.progress_hours >= e.needed_hours - ROUNDING_HOURS:
			e.progress_hours = e.needed_hours
			e.state = Enums.EggState.READY
			egg_ready.emit(e.id)
		egg_changed.emit(e.id)
	for id: String in to_hatch:
		hatch(id)


## Hatches a ready egg (Q16: you click it). Returns the new creature's id, or "".
func hatch(id: String) -> String:
	var e := get_egg(id)
	if e == null or e.state != Enums.EggState.READY:
		return ""
	var c := CreatureState.add_from_egg(e)
	eggs.erase(id)
	egg_hatched.emit(id, c.id)
	_fill_incubators()
	return c.id


## How fast incubation runs now: ×1.25 while a Salamander is awake on the strip.
func incubation_rate() -> float:
	for id: String in CreatureState.active_ids():
		var c := CreatureState.get_creature(id)
		if c.species_id == &"salamander" and c.activity != Enums.Activity.SLEEP:
			return SALAMANDER_WARMTH
	return 1.0


## Eggs waiting in storage, oldest first.
func stored_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in ids():
		if eggs[id].state == Enums.EggState.STORED:
			out.append(id)
	return out


## Moves stored eggs into free incubators, oldest first.
func _fill_incubators() -> void:
	for id: String in stored_ids():
		if not incubate(id):
			return


## Growth hours of incubation left.
func hours_left(id: String) -> float:
	var e := get_egg(id)
	return maxf(0.0, e.needed_hours - e.progress_hours) if e != null else 0.0


func to_save() -> Dictionary:
	var list: Array[Dictionary] = []
	for id: String in ids():
		list.append(eggs[id].to_dict())
	return {"eggs": list, "incubators": incubators}


func from_save(d: Dictionary) -> void:
	eggs.clear()
	incubators = maxi(1, int(d.get("incubators", 1)))
	var list: Array = d.get("eggs", [])
	for entry: Variant in list:
		if entry is Dictionary:
			var e := EggInstance.from_dict(entry)
			if e.id != "":
				eggs[e.id] = e
