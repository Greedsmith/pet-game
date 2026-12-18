class_name DefaultBiomes
extends RefCounted
## Biome table (game design §3.1). M2 has two; the other six (Lake shore,
## Sky cliffs, Grove, Snowfield, Ruins, Night garden) come later.


static func build() -> Array[BiomeData]:
	var out: Array[BiomeData] = []
	out.append(_biome(&"meadow", "Meadow", "Soft grass and wildflowers. Home to creatures of air, earth and nature.",
		[&"air", &"earth", &"nature"], Color("6fae4f"), Color("4f8a3c"), Color("8a5a3b"), Color("6d452d")))
	out.append(_biome(&"volcano", "Volcano", "Warm black rock with glowing cracks. Home to creatures of fire and metal.",
		[&"fire", &"metal"], Color("7a6a5a"), Color("4a3f38"), Color("3d3230"), Color("d0603a")))
	return out


static func _biome(id: StringName, biome_name: String, description: String, elements: Array[StringName], grass: Color, grass_dark: Color, soil: Color, soil_dark: Color) -> BiomeData:
	var b := BiomeData.new()
	b.id = id
	b.display_name = biome_name
	b.description = description
	b.elements = elements
	b.grass = grass
	b.grass_dark = grass_dark
	b.soil = soil
	b.soil_dark = soil_dark
	return b
