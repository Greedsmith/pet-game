class_name CreatureInstance
extends RefCounted
## One creature (technical design §5.2). Saved; stores ids, never Resources.
## Fields ending in `_at` are SimClock seconds; `_unix` are real dates for display.

var id: String = ""
var name: String = ""
var species_id: StringName = &""
var stage: int = Enums.Stage.BABY
## Growth hours inside the current stage.
var growth: float = 0.0
var needs: Dictionary[StringName, float] = {}
var bond: float = 0.0
var location: int = Enums.Location.STRIP
var status: int = Enums.Status.ACTIVE
var favorite: bool = false
var hatched_at_unix: float = 0.0
var last_pet_at: float = -1.0e9
## Average need satisfaction for each finished stage (shown in the Journal).
var care_history: Array[float] = []
var stage_care_sum: float = 0.0
var stage_seconds: float = 0.0
## Personality (game design §9.3): one or two of Traits.ALL.
var traits: Array[StringName] = []
## What it's doing (Enums.Activity), until when (0 = until a need says so),
## and when it next decides.
var activity: int = Enums.Activity.IDLE
var activity_until: float = 0.0
var next_think_at: float = 0.0
## Who it's playing with ("" for a game on its own or with you).
var play_partner: String = ""
## Sick below 30 health until it's back to 50 (Needs.SICK_BELOW, CURED_AT).
var sick: bool = false
## How long Hunger / Cleanliness have been at 0 (health falls after a while).
var hunger_zero_seconds: float = 0.0
var dirt_zero_seconds: float = 0.0
var last_play_at: float = -1.0e9
## Which habitat segment of the strip it lives in (HabitatState).
var segment_index: int = 0
## Seconds towards its next Gleam drop (CreatureState.GLEAM_SECONDS).
var gleam_progress: float = 0.0


func to_dict() -> Dictionary:
	return {
		"id": id,
		"name": name,
		"species_id": String(species_id),
		"stage": stage,
		"growth": growth,
		"needs": _needs_to_dict(),
		"bond": bond,
		"location": location,
		"status": status,
		"favorite": favorite,
		"hatched_at_unix": hatched_at_unix,
		"last_pet_at": last_pet_at,
		"care_history": care_history.duplicate(),
		"stage_care_sum": stage_care_sum,
		"stage_seconds": stage_seconds,
		"traits": _strings(traits),
		"activity": activity,
		"activity_until": activity_until,
		"next_think_at": next_think_at,
		"play_partner": play_partner,
		"sick": sick,
		"hunger_zero_seconds": hunger_zero_seconds,
		"dirt_zero_seconds": dirt_zero_seconds,
		"last_play_at": last_play_at,
		"segment_index": segment_index,
		"gleam_progress": gleam_progress,
	}


static func from_dict(d: Dictionary) -> CreatureInstance:
	var c := CreatureInstance.new()
	c.id = str(d.get("id", ""))
	c.name = str(d.get("name", ""))
	c.species_id = StringName(str(d.get("species_id", "")))
	c.stage = int(d.get("stage", Enums.Stage.BABY))
	c.growth = float(d.get("growth", 0.0))
	var saved_needs: Dictionary = d.get("needs", {})
	c.needs = Needs.fresh()
	for key: Variant in saved_needs:
		c.needs[StringName(str(key))] = float(saved_needs[key])
	c.bond = float(d.get("bond", 0.0))
	c.location = int(d.get("location", Enums.Location.STRIP))
	c.status = int(d.get("status", Enums.Status.ACTIVE))
	c.favorite = bool(d.get("favorite", false))
	c.hatched_at_unix = float(d.get("hatched_at_unix", 0.0))
	c.last_pet_at = float(d.get("last_pet_at", -1.0e9))
	var history: Array = d.get("care_history", [])
	for v: Variant in history:
		c.care_history.append(float(v))
	c.stage_care_sum = float(d.get("stage_care_sum", 0.0))
	c.stage_seconds = float(d.get("stage_seconds", 0.0))
	var saved_traits: Array = d.get("traits", [])
	for t: Variant in saved_traits:
		if StringName(str(t)) in Traits.ALL:
			c.traits.append(StringName(str(t)))
	c.activity = int(d.get("activity", Enums.Activity.IDLE))
	c.activity_until = float(d.get("activity_until", 0.0))
	c.next_think_at = float(d.get("next_think_at", 0.0))
	c.play_partner = str(d.get("play_partner", ""))
	c.sick = bool(d.get("sick", false))
	c.hunger_zero_seconds = float(d.get("hunger_zero_seconds", 0.0))
	c.dirt_zero_seconds = float(d.get("dirt_zero_seconds", 0.0))
	c.last_play_at = float(d.get("last_play_at", -1.0e9))
	c.segment_index = int(d.get("segment_index", 0))
	c.gleam_progress = float(d.get("gleam_progress", 0.0))
	return c


static func _strings(list: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for v: StringName in list:
		out.append(String(v))
	return out


func _needs_to_dict() -> Dictionary:
	var out := {}
	for key: StringName in needs:
		out[String(key)] = needs[key]
	return out
