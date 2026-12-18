class_name FoodData
extends ItemData
## Food: how much of each need it refills, and its diet tag (fish, grain, ...).

@export var restores: Dictionary[StringName, float] = {}
@export var diet_tag: StringName
