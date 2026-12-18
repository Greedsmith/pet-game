extends Node
## Load and save (technical design §9). Registered LAST, so every State is
## ready before it loads. A save is versioned JSON with one section per stateful
## autoload, written atomically (save.tmp, then rename over save.json). The
## backups save.bak1..3 rotate at most every 10 minutes and on the first save of
## each run; if save.json doesn't parse, the newest good backup is loaded.
##
## Nothing happens while the game is closed (Q46): loading only puts the world
## back exactly as it was saved. `saved_at_unix` is for display only.
## Autoload order: see README.md "Autoload order".

signal saved(path: String)
signal loaded(source: String)

const SAVE_VERSION: int = 1
const SAVE_DIR: String = "user://save/"
const TEST_SAVE_DIR: String = "user://test-save/"
const SAVE_FILE: String = "save.json"
const BACKUPS: int = 3
const AUTOSAVE_SECONDS: float = 60.0
const BACKUP_EVERY_MSEC: int = 10 * 60 * 1000

## Save-file section key = autoload name, in autoload order (load order too).
const SECTIONS: Array[String] = ["GameState", "SimClock", "EconomyState", "InventoryState", "UpgradeState", "HabitatState", "CreatureState", "EggState", "PeddlerState"]

## True with the user arg `--test` (headless tests): no automatic load, no
## autosave, the clock doesn't tick on its own, and files go to TEST_SAVE_DIR.
var test_mode: bool = false
## `-- --save-slot=NAME` keeps a separate save in user://save-NAME/ (testing).
var save_dir: String = SAVE_DIR
var autosave_enabled: bool = true
## "save.json", "save.bak1".., "new" (no save found) or "" before loading.
var loaded_from: String = ""
var saves_written: int = 0

var _autosave_left: float = AUTOSAVE_SECONDS
var _last_backup_msec: int = -BACKUP_EVERY_MSEC
var _save_queued: bool = false


func _ready() -> void:
	var opts := CmdArgs.parse(OS.get_cmdline_user_args())
	test_mode = opts.has("test")
	if test_mode:
		SimClock.paused = true
		autosave_enabled = false
		save_dir = TEST_SAVE_DIR
		return
	var slot := CmdArgs.get_string(opts, "save-slot", "")
	if slot.is_valid_filename() and slot != "":
		save_dir = "user://save-%s/" % slot
	get_tree().auto_accept_quit = false
	EggState.egg_hatched.connect(func(_e: String, _c: String) -> void: queue_save())
	CreatureState.stage_changed.connect(func(_id: String, _a: int, _b: int) -> void: queue_save())
	if not load_game():
		new_game()


func _process(delta: float) -> void:
	if not autosave_enabled:
		return
	_autosave_left -= delta
	if _autosave_left <= 0.0:
		save_game()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			if autosave_enabled:
				quit_game()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if autosave_enabled:
				queue_save()


## Saves, then quits. Use this instead of get_tree().quit().
func quit_game() -> void:
	if autosave_enabled:
		save_game()
	get_tree().quit()


## Saves at the end of this frame (several events in one frame save once).
func queue_save() -> void:
	if _save_queued or not autosave_enabled:
		return
	_save_queued = true
	_flush_queued_save.call_deferred()


func _flush_queued_save() -> void:
	if _save_queued:
		save_game()


## Every State back to a brand-new game, then the first-run setup.
func new_game(seed_value: int = -1) -> void:
	reset_all()
	if seed_value >= 0:
		GameState.seed_rng(seed_value)
	GameState.start_first_run()
	loaded_from = "new"
	loaded.emit(loaded_from)


func reset_all() -> void:
	GameState.reset()
	SimClock.reset()
	EconomyState.reset()
	InventoryState.reset()
	UpgradeState.reset()
	HabitatState.reset()
	CreatureState.reset()
	EggState.reset()
	PeddlerState.reset()


# =============================================================================
# Building and applying save data
# =============================================================================

func build_save_data() -> Dictionary:
	var sections := {}
	for section: String in SECTIONS:
		sections[section] = get_node("/root/" + section).call("to_save")
	return {
		"version": SAVE_VERSION,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "0.0.0")),
		"saved_at_unix": Time.get_unix_time_from_system(),
		"sections": sections,
	}


## Loads every section; missing sections and keys fall back to defaults.
func apply_save_data(data: Dictionary) -> void:
	var migrated := migrate(data)
	var sections: Dictionary = migrated.get("sections", {})
	reset_all()
	for section: String in SECTIONS:
		var section_data: Variant = sections.get(section, {})
		get_node("/root/" + section).call("from_save", section_data if section_data is Dictionary else {})
	# A save from before the starter egg was given (or a hand-edited one with
	# no creatures and no eggs) still gets the first-run setup.
	if not GameState.first_run_done:
		GameState.start_first_run()


## One `if version < N:` block per format change, each with its own test.
func migrate(data: Dictionary) -> Dictionary:
	var d := data.duplicate(true)
	var version := int(d.get("version", 0))
	if version < 1:
		if not d.has("sections"):
			d["sections"] = {}
	d["version"] = SAVE_VERSION
	return d


# =============================================================================
# Files
# =============================================================================

func save_path() -> String:
	return save_dir + SAVE_FILE


func backup_path(n: int) -> String:
	return save_dir + "save.bak%d" % n


func save_game() -> bool:
	_save_queued = false
	_autosave_left = AUTOSAVE_SECONDS
	var dir_abs := ProjectSettings.globalize_path(save_dir)
	if DirAccess.make_dir_recursive_absolute(dir_abs) != OK:
		push_error("SaveManager: can't create %s" % dir_abs)
		return false
	var tmp_path := save_dir + "save.tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: can't write %s" % tmp_path)
		return false
	f.store_string(JSON.stringify(build_save_data(), "\t"))
	f.flush()
	f.close()
	if Time.get_ticks_msec() - _last_backup_msec >= BACKUP_EVERY_MSEC:
		_rotate_backups()
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp_path), ProjectSettings.globalize_path(save_path()))
	if err != OK:
		push_error("SaveManager: rename failed (%s)" % error_string(err))
		return false
	saves_written += 1
	saved.emit(save_path())
	return true


## bak2 -> bak3, bak1 -> bak2, then a copy of the current good save -> bak1.
func _rotate_backups() -> void:
	_last_backup_msec = Time.get_ticks_msec()
	if read_valid(save_path()) == null:
		return
	for n: int in range(BACKUPS, 1, -1):
		var older := ProjectSettings.globalize_path(backup_path(n - 1))
		if FileAccess.file_exists(backup_path(n - 1)):
			DirAccess.rename_absolute(older, ProjectSettings.globalize_path(backup_path(n)))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path()), ProjectSettings.globalize_path(backup_path(1)))


## Loads save.json, or the newest backup that parses. False if none does.
func load_game() -> bool:
	var candidates: Array[String] = [save_path()]
	for n: int in range(1, BACKUPS + 1):
		candidates.append(backup_path(n))
	for path: String in candidates:
		var data: Variant = read_valid(path)
		if data != null:
			apply_save_data(data)
			loaded_from = path.get_file()
			if path != save_path():
				push_warning("SaveManager: save.json was unreadable, loaded %s instead" % loaded_from)
			loaded.emit(loaded_from)
			return true
	return false


## Makes the next save rotate the backups, however recent the last rotation.
func backup_on_next_save() -> void:
	_last_backup_msec = -BACKUP_EVERY_MSEC


func has_save() -> bool:
	return FileAccess.file_exists(save_path())


func delete_save() -> void:
	var paths: Array[String] = [save_path(), save_dir + "save.tmp"]
	for n: int in range(1, BACKUPS + 1):
		paths.append(backup_path(n))
	for p: String in paths:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	backup_on_next_save()


## The parsed save, or null if the file is missing or isn't a save.
func read_valid(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	var parsed: Variant = json.data
	if not parsed is Dictionary or not (parsed as Dictionary).has("sections"):
		return null
	return parsed
