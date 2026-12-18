class_name ItemData
extends Resource
## Base item definition (technical design §5.1).

@export var id: StringName
@export var display_name: String
@export var description: String
@export var category: StringName
@export var tags: Array[StringName] = []
@export var mythologies: Array[StringName] = []
@export var sensitive: bool = false
