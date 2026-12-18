class_name SpeciesData
extends Resource
## A species definition (technical design §5.1). Read-only at runtime; built
## from content/DefaultSpecies.gd. M1 uses a subset of the planned fields.

@export var id: StringName
@export var display_name: String
@export var families: Array[StringName] = []
@export var rarity: Enums.Rarity = Enums.Rarity.UNCOMMON
@export var elements: Array[StringName] = []
## Content-filter keys (Q21); a species is available if any of them is on.
@export var mythologies: Array[StringName] = []
## Shown in the bestiary, e.g. "European (Welsh, Germanic, heraldic)".
@export var origin_label: String
@export var sensitive: bool = false
## Which list in content/names/ suggests names for it.
@export var name_list: StringName = &"european"
## Diet tags it likes (§10.2): liked food also lifts happiness.
@export var diet_likes: Array[StringName] = []
@export var phase: StringName = &"mvp"
## Bathes at the pond more readily (water creatures).
@export var water_lover: bool = false
## Placeholder art until real sprites (M6): which drawing (&"dragon",
## &"griffin", &"kelpie", &"salamander"), its size, main and belly colour.
@export var placeholder_shape: StringName = &"dragon"
@export var placeholder_scale: Vector2 = Vector2.ONE
@export var placeholder_body: Color = Color.WHITE
@export var placeholder_belly: Color = Color.WHITE
@export var egg_base: Color = Color.WHITE
@export var egg_spots: Color = Color.WHITE
