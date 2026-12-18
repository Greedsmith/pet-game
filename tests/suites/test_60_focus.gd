extends TestSuite
## The focus panel's creature (game design §3.2): newborns take the focus,
## picking another moves it, and it survives a save.


func test_fresh_game_has_no_focus_until_the_first_hatch() -> void:
	check_eq(CreatureState.focus_id, "", "the panel shows the egg")
	var id := TestUtil.hatch_starter()
	check_eq(CreatureState.focus_id, id, "the newborn takes the focus")


func test_focus_moves_to_the_picked_creature() -> void:
	var first := TestUtil.hatch_starter()
	var second := EggState.hatch(_ready_egg())
	check_eq(CreatureState.focus_id, second, "the second newborn takes it")
	var changes := watch(CreatureState.focus_changed)
	CreatureState.focus(first)
	check_eq(CreatureState.focus_id, first, "picked")
	check_eq(changes.size(), 1, "one signal")
	CreatureState.focus(first)
	check_eq(changes.size(), 1, "picking it again changes nothing")
	CreatureState.focus("cr_999999")
	check_eq(CreatureState.focus_id, first, "unknown ids are ignored")


func test_focus_is_saved() -> void:
	var first := TestUtil.hatch_starter()
	EggState.hatch(_ready_egg())
	CreatureState.focus(first)
	var saved := CreatureState.to_save()
	CreatureState.reset()
	check_eq(CreatureState.focus_id, "", "reset clears it")
	CreatureState.from_save(saved)
	check_eq(CreatureState.focus_id, first, "restored")


func test_saves_from_before_the_panel_focus_the_first_creature() -> void:
	var first := TestUtil.hatch_starter()
	EggState.hatch(_ready_egg())
	var saved := CreatureState.to_save()
	saved.erase("focus")
	CreatureState.from_save(saved)
	check_eq(CreatureState.focus_id, first, "the first creature")


## Adds an egg and incubates it until it's ready; returns its id.
func _ready_egg() -> String:
	var egg := EggState.add_egg(&"western_dragon", Enums.Origin.FOUND)
	SimClock.advance_world(EggState.hours_left(egg.id) * 3600.0 + 1.0, 60.0)
	return egg.id
