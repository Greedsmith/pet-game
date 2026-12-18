extends TestSuite
## Saves: a full round trip, nothing changing while the game is closed,
## backups, and old or broken files.


## Everything that is saved, as one JSON string (comparable).
func _snapshot() -> String:
	var data := SaveManager.build_save_data()
	data.erase("saved_at_unix")
	return JSON.stringify(data, "", true)


func _play_a_while() -> String:
	var id := TestUtil.hatch_starter()
	CreatureState.feed(id, &"pond_fish")
	CreatureState.pet(id)
	CreatureState.rename(id, "Cinder")
	SimClock.advance_world(2.5 * 3600.0, 60.0)
	EggState.add_egg(&"western_dragon", Enums.Origin.FOUND)
	return id


func test_round_trip_through_json() -> void:
	_play_a_while()
	var before := _snapshot()
	var text := JSON.stringify(SaveManager.build_save_data())
	TestUtil.fresh_game(999)
	check(_snapshot() != before, "the fresh game differs")
	SaveManager.apply_save_data(JSON.parse_string(text))
	check_eq(_snapshot(), before, "every saved field comes back exactly")


func test_round_trip_through_the_file() -> void:
	var id := _play_a_while()
	var c := CreatureState.get_creature(id)
	var before := _snapshot()
	var stage := c.stage
	var growth := c.growth
	check(SaveManager.save_game(), "saved")
	check(SaveManager.has_save(), "file exists")
	SimClock.advance_world(5.0 * 3600.0, 60.0)
	check(SaveManager.load_game(), "loaded")
	check_eq(SaveManager.loaded_from, "save.json", "from the main file")
	check_eq(_snapshot(), before, "back to the saved state")
	var again := CreatureState.get_creature(id)
	check_eq(again.name, "Cinder", "name")
	check_eq(again.stage, stage, "stage")
	check_near(again.growth, growth, "growth")


func test_nothing_changes_while_closed() -> void:
	_play_a_while()
	var data := SaveManager.build_save_data()
	var before := _snapshot()
	# As if the game was closed for three days.
	data["saved_at_unix"] = float(data["saved_at_unix"]) - 3.0 * 86400.0
	TestUtil.fresh_game(1)
	SaveManager.apply_save_data(JSON.parse_string(JSON.stringify(data)))
	check_eq(_snapshot(), before, "no growth, no drain, no hatching for time away")


func test_random_numbers_continue_after_a_load() -> void:
	_play_a_while()
	var text := JSON.stringify(SaveManager.build_save_data())
	var expected: Array[int] = []
	for i: int in 5:
		expected.append(GameState.rng.randi())
	SaveManager.apply_save_data(JSON.parse_string(text))
	var actual: Array[int] = []
	for i: int in 5:
		actual.append(GameState.rng.randi())
	check_eq(actual, expected, "the 64-bit RNG state survives JSON")


func test_broken_save_falls_back_to_a_backup() -> void:
	_play_a_while()
	check(SaveManager.save_game(), "first save")
	var good := _snapshot()
	SimClock.advance_world(600.0, 60.0)
	SaveManager.backup_on_next_save()
	check(SaveManager.save_game(), "second save rotates the first into bak1")
	check(FileAccess.file_exists(SaveManager.backup_path(1)), "bak1 written")
	var f := FileAccess.open(SaveManager.save_path(), FileAccess.WRITE)
	f.store_string("{ this is not json")
	f.close()
	check(SaveManager.load_game(), "still loads")
	check_eq(SaveManager.loaded_from, "save.bak1", "from the newest backup")
	check_eq(_snapshot(), good, "the backup's state")


func test_backups_rotate_and_keep_three() -> void:
	for i: int in 5:
		SimClock.advance_world(60.0)
		SaveManager.backup_on_next_save()
		SaveManager.save_game()
	for n: int in range(1, 4):
		check(FileAccess.file_exists(SaveManager.backup_path(n)), "bak%d exists" % n)
	check(not FileAccess.file_exists(SaveManager.save_dir + "save.bak4"), "no bak4")
	check(not FileAccess.file_exists(SaveManager.save_dir + "save.tmp"), "no temp file left")
	var newest: Dictionary = SaveManager.read_valid(SaveManager.backup_path(1))
	var oldest: Dictionary = SaveManager.read_valid(SaveManager.backup_path(3))
	check(float(newest["sections"]["SimClock"]["sim_seconds"]) > float(oldest["sections"]["SimClock"]["sim_seconds"]), "bak1 is the newest")


func test_no_save_at_all() -> void:
	SaveManager.delete_save()
	check(not SaveManager.load_game(), "nothing to load")


func test_unversioned_or_empty_saves_still_load() -> void:
	SaveManager.apply_save_data({})
	check(GameState.first_run_done, "an empty save becomes a new game")
	check_eq(EggState.eggs.size(), 1, "with the starter egg")
	var migrated := SaveManager.migrate({"sections": {"SimClock": {"sim_seconds": 42.0}}})
	check_eq(int(migrated["version"]), SaveManager.SAVE_VERSION, "migrated to the current version")
	SaveManager.apply_save_data(migrated)
	check_near(SimClock.sim_seconds, 42.0, "keeps what it had")


func test_ignores_junk_in_sections() -> void:
	SaveManager.apply_save_data({"version": 1, "sections": {"CreatureState": "junk", "EggState": {"eggs": ["junk", {}]}}})
	check_eq(CreatureState.creatures.size(), 0, "junk section ignored")
	check_eq(EggState.eggs.size(), 1, "only the starter egg (junk entries skipped)")
