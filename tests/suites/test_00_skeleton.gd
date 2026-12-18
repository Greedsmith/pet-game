extends TestSuite
## The skeleton boots headless, autoloads exist in order, helpers work.

const EXPECTED_AUTOLOAD_ORDER: Array[String] = [
	"ContentDB",
	"GameState",
	"SimClock",
	"WorldState",
	"EconomyState",
	"InventoryState",
	"UpgradeState",
	"HabitatState",
	"CreatureState",
	"EggState",
	"PeddlerState",
	"WindowManager",
	"SaveManager",
]


func test_autoloads_registered_in_order() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var names: Array[String] = []
	for child: Node in root.get_children():
		if child != root.get_tree().current_scene:
			names.append(String(child.name))
	check_eq(names, EXPECTED_AUTOLOAD_ORDER, "exactly these autoloads, in the documented order (README)")


func test_window_manager_is_inert_headless() -> void:
	check(not WindowManager.enabled, "WindowManager does nothing without a display")
	var rects: Array[Rect2] = [Rect2(10, 10, 5, 5)]
	WindowManager.update_passthrough(50.0, rects, Rect2(0, 60, 10, 10))
	check_eq(WindowManager.passthrough_updates, 0, "no passthrough calls when headless")


func test_cmd_args_parse() -> void:
	var opts := CmdArgs.parse(PackedStringArray(["--scale=3", "--windowed", "--width=0.5", "plain", "--", "--edge=top"]))
	check_eq(CmdArgs.get_int(opts, "scale", 0), 3, "int option")
	check(opts.has("windowed"), "bare flag")
	check_near(CmdArgs.get_float(opts, "width", 1.0), 0.5, "float option")
	check_eq(CmdArgs.get_string(opts, "edge", "bottom"), "top", "string option")
	check(not opts.has("plain"), "non-option words are ignored")
	check_eq(CmdArgs.get_int(opts, "missing", 7), 7, "fallback when missing")
	var bad := CmdArgs.parse(PackedStringArray(["--scale=big"]))
	check_eq(CmdArgs.get_int(bad, "scale", 2), 2, "fallback when not a number")
