class_name CreatureView
extends PlaceholderCreature
## Shows one CreatureInstance on the strip. It reads state and listens to
## signals; anything the player does goes through CreatureState.

## Body size per stage in art pixels (placeholder art until M6).
const STAGE_SIZES: Dictionary[int, Vector2i] = {
	Enums.Stage.BABY: Vector2i(10, 7),
	Enums.Stage.CHILD: Vector2i(13, 9),
	Enums.Stage.TEEN: Vector2i(16, 11),
	Enums.Stage.ADULT: Vector2i(19, 13),
	Enums.Stage.ELDER: Vector2i(19, 13),
}
const STAGE_SPEEDS: Dictionary[int, float] = {
	Enums.Stage.BABY: 5.0,
	Enums.Stage.CHILD: 8.0,
	Enums.Stage.TEEN: 10.0,
	Enums.Stage.ADULT: 9.0,
	Enums.Stage.ELDER: 6.0,
}
## Below this a need shows a thought bubble.
const LOW_NEED: float = 25.0
const SICK_TINT := Color("9fc27a")
## How each activity looks on the strip (PlaceholderCreature.pose).
const POSES: Dictionary[int, StringName] = {
	Enums.Activity.SLEEP: &"sleep",
	Enums.Activity.PLAY: &"play",
	Enums.Activity.EAT: &"stay",
	Enums.Activity.BATHE: &"stay",
	Enums.Activity.SULK: &"slow",
	Enums.Activity.SICK: &"slow",
}

var creature_id: String = ""
var stage: int = Enums.Stage.BABY


## Copies what the view shows from the creature's state. Cheap; call it
## whenever the creature changes.
func sync() -> void:
	var c := CreatureState.get_creature(creature_id)
	if c == null:
		return
	var species := ContentDB.get_species(c.species_id)
	if species != null:
		body_color = species.placeholder_body
		belly_color = species.placeholder_belly
		if c.sick:
			body_color = body_color.lerp(SICK_TINT, 0.35)
	display_name = c.name
	subtitle = "%s · %s" % [Enums.stage_name(c.stage), Enums.activity_name(c.activity)]
	pose = POSES.get(c.activity, &"")
	speed_factor = Traits.factor(c.traits, &"walk_speed")
	if c.stage != stage or body_size != STAGE_SIZES.get(c.stage, body_size):
		stage = c.stage
		body_size = STAGE_SIZES.get(c.stage, Vector2i(18, 12))
		speed = STAGE_SPEEDS.get(c.stage, 8.0)
		refresh_bounds()
		queue_redraw()
	status_icon = need_icon(c)


## The thought bubble for the most pressing need (&"" if none): sick first,
## then hungry, dirty, sad. Sleepers show their z's instead.
static func need_icon(c: CreatureInstance) -> StringName:
	if c.activity == Enums.Activity.SLEEP:
		return &""
	if c.sick:
		return &"sick"
	if c.needs.get(&"hunger", 100.0) < LOW_NEED:
		return &"hungry"
	if c.needs.get(&"cleanliness", 100.0) < LOW_NEED:
		return &"dirty"
	if c.needs.get(&"happiness", 100.0) < LOW_NEED:
		return &"sad"
	return &""


## Dragon details: horn nubs from Child, wings from Teen, spines on Adults.
func _draw_details(w: int, h: int, bob: int, facing: int, outline: Color) -> void:
	var head_x := w / 2.0 - 6.0 if facing > 0 else -w / 2.0
	if stage >= Enums.Stage.CHILD:
		var horn := Color("efe3c8")
		draw_rect(Rect2(head_x + (1.0 if facing > 0 else 3.0), -h - 6 - bob, 1, 1), horn)
		if stage >= Enums.Stage.TEEN:
			draw_rect(Rect2(head_x + (3.0 if facing > 0 else 1.0), -h - 7 - bob, 1, 2), horn)
	if stage >= Enums.Stage.TEEN:
		var wing := body_color.darkened(0.25)
		var flap := 1 if _frame % 2 == 0 else 0
		var wx := -3.0 if facing > 0 else -1.0
		draw_rect(Rect2(wx - 1, -h - 3 - bob - flap, 6, 1), outline)
		draw_rect(Rect2(wx, -h - 2 - bob - flap, 5, 2), wing)
	if stage >= Enums.Stage.ADULT:
		for i: int in 3:
			var sx := (-w / 2.0 + 3.0 + i * 3.0) if facing > 0 else (w / 2.0 - 4.0 - i * 3.0)
			draw_rect(Rect2(sx, -h - 1 - bob, 1, 1), outline)
