class_name TestSuite
extends RefCounted
## Base class for headless test suites. Every method whose name starts with
## "test_" is run by tests/TestRunner.gd on a fresh, seeded game.

var failures: Array[String] = []
var checks: int = 0
var _watches: Array[Dictionary] = []


## Optional per-suite setup, run after TestUtil.fresh_game() for every test.
func before_each() -> void:
	pass


## Records every emission of `sig` as an Array of its arguments. Disconnected
## automatically after the test.
func watch(sig: Signal) -> Array:
	var events: Array = []
	var recorder := func(...args: Array) -> void:
		events.append(args)
	sig.connect(recorder)
	_watches.append({"signal": sig, "callable": recorder})
	return events


## Called by the runner after each test.
func cleanup() -> void:
	for w: Dictionary in _watches:
		var sig: Signal = w["signal"]
		var c: Callable = w["callable"]
		if sig.is_connected(c):
			sig.disconnect(c)
	_watches.clear()


func check(condition: bool, message: String) -> bool:
	checks += 1
	if not condition:
		failures.append(message)
	return condition


func check_eq(actual: Variant, expected: Variant, message: String) -> bool:
	checks += 1
	if typeof(actual) != typeof(expected) and not (_is_number(actual) and _is_number(expected)):
		failures.append("%s (expected %s [%s], got %s [%s])" % [message, str(expected), type_string(typeof(expected)), str(actual), type_string(typeof(actual))])
		return false
	if actual != expected:
		failures.append("%s (expected %s, got %s)" % [message, str(expected), str(actual)])
		return false
	return true


func check_near(actual: float, expected: float, message: String, epsilon: float = 1e-6) -> bool:
	checks += 1
	if absf(actual - expected) > epsilon:
		failures.append("%s (expected %.6f, got %.6f)" % [message, expected, actual])
		return false
	return true


func fail(message: String) -> void:
	checks += 1
	failures.append(message)


func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT
