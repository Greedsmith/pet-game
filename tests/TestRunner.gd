extends Node
## Headless test runner. Run with:
##   godot --headless --path . res://tests/TestRunner.tscn -- --test [--only=<substring>]
## (or tools/run_tests.sh). Runs every tests/suites/*.gd, prints PASS/FAIL per
## test, fails a test on any script error raised while it ran, and exits with
## code 1 if anything failed.

const SUITE_DIR: String = "res://tests/suites/"
## Safety net: if the runner itself breaks, quit with code 2 instead of hanging.
const WATCHDOG_SECONDS: float = 900.0


class ErrorCounter extends Logger:
	var count: int = 0
	var last: String = ""
	var _mutex: Mutex = Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		count += 1
		last = "%s:%d in %s(): %s %s" % [file, line, function, code, rationale]
		_mutex.unlock()


var _errors: ErrorCounter = ErrorCounter.new()


func _ready() -> void:
	OS.add_logger(_errors)
	get_tree().create_timer(WATCHDOG_SECONDS).timeout.connect(_on_watchdog)
	_run.call_deferred()


func _on_watchdog() -> void:
	print("FAIL  test runner watchdog fired (runner aborted?)")
	get_tree().quit(2)


func _run() -> void:
	var only := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.substr(7)
	var passed := 0
	var failed := 0
	var total_checks := 0
	var failed_names: Array[String] = []
	for path: String in _suite_paths():
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			print("FAIL  %s (could not load: parse error?)" % path)
			failed += 1
			failed_names.append(path)
			continue
		var suite_name := path.get_file().get_basename()
		var probe: TestSuite = script.new()
		for method: Dictionary in probe.get_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			if only != "" and not (suite_name + "." + test_name).contains(only):
				continue
			var suite: TestSuite = script.new()
			TestUtil.fresh_game()
			suite.before_each()
			var errors_before := _errors.count
			suite.call(test_name)
			suite.cleanup()
			var new_errors := _errors.count - errors_before
			if new_errors > 0:
				suite.fail("%d script error(s) during test; last: %s" % [new_errors, _errors.last])
			total_checks += suite.checks
			var label := "%s.%s" % [suite_name, test_name]
			if suite.failures.is_empty():
				passed += 1
				print("PASS  %s (%d checks)" % [label, suite.checks])
			else:
				failed += 1
				failed_names.append(label)
				print("FAIL  %s" % label)
				for f: String in suite.failures:
					print("        - " + f)
	print("")
	print("==== %d passed, %d failed, %d checks ====" % [passed, failed, total_checks])
	for n: String in failed_names:
		print("  failed: " + n)
	get_tree().quit(1 if failed > 0 else 0)


func _suite_paths() -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(SUITE_DIR)
	if dir == null:
		return out
	for f: String in dir.get_files():
		if f.ends_with(".gd"):
			out.append(SUITE_DIR + f)
	out.sort()
	return out
