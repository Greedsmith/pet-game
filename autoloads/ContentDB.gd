extends Node
## Every definition, looked up by id (technical design §6), built from the
## content/ tables at startup. The content filter (Q21: mythologies and the
## sensitive setting) arrives in M6; until then everything is available.

const NAMES_DIR: String = "res://content/names/"

var species: Dictionary[StringName, SpeciesData] = {}
var foods: Dictionary[StringName, FoodData] = {}
var biomes: Dictionary[StringName, BiomeData] = {}
var _name_lists: Dictionary[StringName, PackedStringArray] = {}


func _ready() -> void:
	build()


func build() -> void:
	species.clear()
	for s: SpeciesData in DefaultSpecies.build():
		species[s.id] = s
	foods.clear()
	for f: FoodData in DefaultFoods.build():
		foods[f.id] = f
	biomes.clear()
	for b: BiomeData in DefaultBiomes.build():
		biomes[b.id] = b
	_name_lists.clear()


func get_species(id: StringName) -> SpeciesData:
	return species.get(id, null)


func get_food(id: StringName) -> FoodData:
	return foods.get(id, null)


func get_biome(id: StringName) -> BiomeData:
	return biomes.get(id, null)


func is_available(_id: StringName) -> bool:
	return true


## Default names for a list (content/names/<id>.txt): one per line, # comments.
func name_list(list_id: StringName) -> PackedStringArray:
	if _name_lists.has(list_id):
		return _name_lists[list_id]
	var names := PackedStringArray()
	var file := FileAccess.open(NAMES_DIR + String(list_id) + ".txt", FileAccess.READ)
	if file != null:
		while not file.eof_reached():
			var line := file.get_line().strip_edges()
			if line != "" and not line.begins_with("#"):
				names.append(line)
	_name_lists[list_id] = names
	return names
