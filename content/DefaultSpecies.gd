class_name DefaultSpecies
extends RefCounted
## Species table (technical design §11: add a species here). M1 has the
## Western Dragon only; the full roster is in game design §5.2.


static func build() -> Array[SpeciesData]:
	var out: Array[SpeciesData] = []
	out.append(_species({
		"id": &"western_dragon",
		"display_name": "Western Dragon",
		"families": [&"dragonkin"],
		"rarity": Enums.Rarity.UNCOMMON,
		"elements": [&"fire", &"earth", &"storm", &"frost"],
		"mythologies": [&"european"],
		"origin_label": "European (Welsh, Germanic, heraldic)",
		"name_list": &"european",
		"diet_likes": [&"fish", &"meat", &"spice"],
		"placeholder_body": Color("c8553a"),
		"placeholder_belly": Color("f2c27b"),
		"egg_base": Color("efe3c8"),
		"egg_spots": Color("d0703f"),
	}))
	return out


static func _species(f: Dictionary) -> SpeciesData:
	var s := SpeciesData.new()
	s.id = f["id"]
	s.display_name = f["display_name"]
	s.families.assign(f["families"])
	s.rarity = f["rarity"]
	s.elements.assign(f["elements"])
	s.mythologies.assign(f["mythologies"])
	s.origin_label = f["origin_label"]
	s.name_list = f["name_list"]
	s.diet_likes.assign(f["diet_likes"])
	s.placeholder_body = f["placeholder_body"]
	s.placeholder_belly = f["placeholder_belly"]
	s.egg_base = f["egg_base"]
	s.egg_spots = f["egg_spots"]
	return s
