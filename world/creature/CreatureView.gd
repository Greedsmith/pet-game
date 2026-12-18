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
	Enums.Activity.BATHE: &"bathe",
	Enums.Activity.SULK: &"slow",
	Enums.Activity.SICK: &"slow",
}

var creature_id: String = ""
var stage: int = Enums.Stage.BABY
## Which drawing: &"dragon", &"griffin", &"kelpie", &"salamander".
var shape: StringName = &"dragon"
## Where it bathes (the pond's middle) and eats (the feeder); set by the
## strip. NAN: not there.
var pond_x: float = NAN
var feeder_x: float = NAN


## Copies what the view shows from the creature's state. Cheap; call it
## whenever the creature changes.
func sync() -> void:
	var c := CreatureState.get_creature(creature_id)
	if c == null:
		return
	var species := ContentDB.get_species(c.species_id)
	var size_scale := Vector2.ONE
	if species != null:
		body_color = species.placeholder_body
		belly_color = species.placeholder_belly
		shape = species.placeholder_shape
		size_scale = species.placeholder_scale
		head_color = Color("f4efe6") if shape == &"griffin" else Color(0, 0, 0, 0)
		if c.sick:
			body_color = body_color.lerp(SICK_TINT, 0.45)
	var spread := absi(creature_id.md5_text().hash()) % 9 - 4
	match c.activity:
		Enums.Activity.BATHE:
			target_x = pond_x + spread
		Enums.Activity.EAT:
			target_x = feeder_x + spread
		_:
			target_x = NAN
	display_name = c.name
	subtitle = "%s · %s" % [Enums.stage_name(c.stage), Enums.activity_name(c.activity)]
	pose = POSES.get(c.activity, &"")
	speed_factor = Traits.factor(c.traits, &"walk_speed")
	var wanted := Vector2i((Vector2(STAGE_SIZES.get(c.stage, Vector2i(18, 12))) * size_scale).round())
	if c.stage != stage or body_size != wanted:
		stage = c.stage
		body_size = wanted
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


func _draw_details(w: int, h: int, bob: int, facing: int, outline: Color) -> void:
	match shape:
		&"griffin":
			_draw_griffin(w, h, bob, facing, outline)
		&"kelpie":
			_draw_kelpie(w, h, bob, facing, outline)
		&"salamander":
			_draw_salamander(w, h, bob, facing)
		_:
			_draw_dragon(w, h, bob, facing, outline)


## Griffin: a hooked beak, a tufted tail, folded wings from Child.
func _draw_griffin(w: int, h: int, bob: int, facing: int, outline: Color) -> void:
	var head_x := w / 2.0 - 6.0 if facing > 0 else -w / 2.0
	var beak := Color("e0a030")
	var beak_x := head_x + 6.0 if facing > 0 else head_x - 2.0
	draw_rect(Rect2(beak_x, -h - 2 - bob, 2, 2), beak)
	draw_rect(Rect2(beak_x + (1.0 if facing > 0 else 0.0), -h - bob, 1, 1), beak.darkened(0.3))
	var tail_x := -w / 2.0 - 5.0 if facing > 0 else w / 2.0 + 3.0
	draw_rect(Rect2(tail_x, -h + 2 - bob, 2, 3), body_color.darkened(0.45))
	if stage >= Enums.Stage.CHILD:
		var wing := belly_color.darkened(0.1)
		var flap := 1 if _frame % 2 == 0 and stage >= Enums.Stage.TEEN else 0
		var wx := -4.0 if facing > 0 else -2.0
		var span := 6.0 if stage < Enums.Stage.TEEN else 8.0
		draw_rect(Rect2(wx - 1, -h - 2 - bob - flap, span + 2.0, 1), outline)
		draw_rect(Rect2(wx, -h - 1 - bob - flap, span, 3), wing)
		draw_rect(Rect2(wx + 1, -h + 1 - bob - flap, span - 2.0, 1), wing.darkened(0.2))


## Kelpie: a seaweed mane down the neck, dark hooves, a weedy tail, drips.
func _draw_kelpie(w: int, h: int, bob: int, facing: int, outline: Color) -> void:
	var weed := Color("3f8f5a")
	var neck_x := w / 2.0 - 7.0 if facing > 0 else -w / 2.0 + 5.0
	for i: int in 4:
		var mx := neck_x - i * 2.0 * facing
		draw_rect(Rect2(mx, -h - 2 - bob + i, 2, 3 + (i + _frame) % 2), weed)
	var tail_x := -w / 2.0 - 4.0 if facing > 0 else w / 2.0
	draw_rect(Rect2(tail_x, -h + 4 - bob, 4, 2), weed)
	draw_rect(Rect2(tail_x + (0.0 if facing > 0 else 2.0), -h + 6 - bob, 2, 2), weed.darkened(0.2))
	if pose != &"sleep":
		draw_rect(Rect2(-w / 2.0 + 3, -1, 3, 1), outline.darkened(0.3))
		draw_rect(Rect2(w / 2.0 - 6, -1, 3, 1), outline.darkened(0.3))
	if _frame == 1:
		draw_rect(Rect2(neck_x - 2.0 * facing, -h + 3 - bob + (_frame % 3), 1, 1), Color("8fc8e8"))


## Salamander: little flames flickering along its back.
func _draw_salamander(w: int, h: int, bob: int, facing: int) -> void:
	var flames: Array[Color] = [Color("ffd257"), Color("f08a2c"), Color("e04a2a")]
	var count := maxi(2, w / 4)
	for i: int in count:
		var fx := -w / 2.0 + 2.0 + i * float(w - 4) / count
		var tall := 1 + (i + _frame) % 3
		if pose == &"sleep":
			tall = 1
		draw_rect(Rect2(roundf(fx), -h - tall - bob, 2, tall), flames[(i + _frame) % flames.size()])


## Dragon details: horn nubs from Child, wings from Teen, spines on Adults.
func _draw_dragon(w: int, h: int, bob: int, facing: int, outline: Color) -> void:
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
