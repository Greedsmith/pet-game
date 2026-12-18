class_name BiomeData
extends Resource
## A habitat biome for a strip segment (game design §3.1). Read-only at
## runtime; built from content/DefaultBiomes.gd. Creatures whose element is
## in `elements` are at home there.

@export var id: StringName
@export var display_name: String
@export var description: String
@export var elements: Array[StringName] = []
## Placeholder ground colours until the art pass.
@export var grass: Color = Color.WHITE
@export var grass_dark: Color = Color.WHITE
@export var soil: Color = Color.WHITE
@export var soil_dark: Color = Color.WHITE
