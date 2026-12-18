class_name EggInstance
extends RefCounted
## One egg (technical design §5.2). M1: no genome, warmth or chilling yet.

var id: String = ""
var species_id: StringName = &""
var origin: int = Enums.Origin.STARTER
var state: int = Enums.EggState.STORED
var incubator_index: int = -1
var progress_hours: float = 0.0
var needed_hours: float = 0.5
var parent_ids: Array[String] = []
var laid_at_unix: float = 0.0


func to_dict() -> Dictionary:
	return {
		"id": id,
		"species_id": String(species_id),
		"origin": origin,
		"state": state,
		"incubator_index": incubator_index,
		"progress_hours": progress_hours,
		"needed_hours": needed_hours,
		"parent_ids": parent_ids.duplicate(),
		"laid_at_unix": laid_at_unix,
	}


static func from_dict(d: Dictionary) -> EggInstance:
	var e := EggInstance.new()
	e.id = str(d.get("id", ""))
	e.species_id = StringName(str(d.get("species_id", "")))
	e.origin = int(d.get("origin", Enums.Origin.STARTER))
	e.state = int(d.get("state", Enums.EggState.STORED))
	e.incubator_index = int(d.get("incubator_index", -1))
	e.progress_hours = float(d.get("progress_hours", 0.0))
	e.needed_hours = float(d.get("needed_hours", 0.5))
	var parents: Array = d.get("parent_ids", [])
	for p: Variant in parents:
		e.parent_ids.append(str(p))
	e.laid_at_unix = float(d.get("laid_at_unix", 0.0))
	return e
