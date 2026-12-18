class_name DefaultFoods
extends RefCounted
## Food table. Until the garden (M5) these come from the pond (fish), your
## starting stock and the Peddler; you hold them in the inventory.


static func build() -> Array[FoodData]:
	var out: Array[FoodData] = []
	out.append(_food(&"pond_fish", "Pond fish", "Caught at the pond. Basic food for fish and meat eaters.", &"fish", 40.0))
	out.append(_food(&"sunwheat", "Sunwheat", "A quick-growing grain. Basic food for grain eaters.", &"grain", 30.0))
	out.append(_food(&"ember_pepper", "Ember pepper", "A fiery little pepper. Fire-loving creatures adore it.", &"spice", 20.0))
	var herb := _food(&"healing_herb", "Healing herb", "A bitter leaf that helps a sick creature get well.", &"herb", 0.0)
	herb.category = &"medicine"
	herb.restores = {&"health": 40.0}
	out.append(herb)
	return out


static func _food(id: StringName, food_name: String, description: String, diet_tag: StringName, hunger: float) -> FoodData:
	var f := FoodData.new()
	f.id = id
	f.display_name = food_name
	f.description = description
	f.category = &"food"
	f.diet_tag = diet_tag
	f.restores = {&"hunger": hunger}
	return f
