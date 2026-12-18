class_name DefaultSpecies
extends RefCounted
## Species table (technical design §11: add a species here). M2 has four of
## the 12 MVP species; the full roster is in game design §5.2. Quirks (the
## dragon's hoard, the griffin's guard duty...) arrive with M6, except the
## Salamander's warmth, which EggState already uses.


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
	out.append(_species({
		"id": &"griffin",
		"display_name": "Griffin",
		"families": [&"chimerae"],
		"rarity": Enums.Rarity.UNCOMMON,
		"elements": [&"air", &"earth", &"storm"],
		"mythologies": [&"greek", &"persian"],
		"origin_label": "Greek, Scythian and Persian",
		"name_list": &"greek",
		"diet_likes": [&"meat", &"fish"],
		"placeholder_shape": &"griffin",
		"placeholder_body": Color("c9a25e"),
		"placeholder_belly": Color("f0dcae"),
		"egg_base": Color("e8d8b0"),
		"egg_spots": Color("8a6a3a"),
	}))
	out.append(_species({
		"id": &"kelpie",
		"display_name": "Kelpie",
		"families": [&"deepborn", &"hoofed"],
		"rarity": Enums.Rarity.UNCOMMON,
		"elements": [&"water", &"frost"],
		"mythologies": [&"celtic"],
		"origin_label": "Scottish",
		"name_list": &"celtic",
		"diet_likes": [&"grain", &"fish"],
		"water_lover": true,
		"placeholder_shape": &"kelpie",
		"placeholder_scale": Vector2(1.15, 1.2),
		"placeholder_body": Color("5a7f95"),
		"placeholder_belly": Color("b4cdd2"),
		"egg_base": Color("cfe3e0"),
		"egg_spots": Color("3f8a7a"),
	}))
	out.append(_species({
		"id": &"salamander",
		"display_name": "Salamander",
		"families": [&"sprites", &"dragonkin"],
		"rarity": Enums.Rarity.COMMON,
		"elements": [&"fire"],
		"mythologies": [&"european"],
		"origin_label": "Renaissance alchemy (Paracelsus)",
		"name_list": &"european",
		"diet_likes": [&"spice", &"grain"],
		"placeholder_shape": &"salamander",
		"placeholder_scale": Vector2(0.8, 0.7),
		"placeholder_body": Color("d8642c"),
		"placeholder_belly": Color("f2b45a"),
		"egg_base": Color("f0c8a0"),
		"egg_spots": Color("d04a2a"),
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
	s.water_lover = f.get("water_lover", false)
	s.placeholder_shape = f.get("placeholder_shape", &"dragon")
	s.placeholder_scale = f.get("placeholder_scale", Vector2.ONE)
	s.placeholder_body = f["placeholder_body"]
	s.placeholder_belly = f["placeholder_belly"]
	s.egg_base = f["egg_base"]
	s.egg_spots = f["egg_spots"]
	return s
