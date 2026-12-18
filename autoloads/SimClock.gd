extends Node
## The one clock behind every timer (technical design §8). It only runs while
## the game is open: nothing happens while it's closed (Q14, Q46), and a
## computer going to sleep counts as closed.

signal sim_advanced(dt: float)

const TICK_INTERVAL: float = 1.0
## At high debug speeds a frame holds many ticks; past this, ticks get longer
## instead (growth and needs are linear within a tick, so nothing is lost).
const MAX_TICKS_PER_FRAME: int = 120
## A frame longer than this means the computer slept or a debugger paused the
## game. That time is dropped, not simulated.
const MAX_FRAME_DELTA: float = 5.0
const MIN_SPEED: float = 0.1
const MAX_SPEED: float = 3600.0

var sim_seconds: float = 0.0
## 1.0 = normal. Not saved: a debug speed never sticks (the player's 0.5×/1×/2×
## setting arrives with SettingsState). Start with `-- --speed=N` to test.
var speed: float = 1.0
var paused: bool = false
var dropped_seconds: float = 0.0

var _accumulator: float = 0.0


func _ready() -> void:
	var opts := CmdArgs.parse(OS.get_cmdline_user_args())
	set_speed(CmdArgs.get_float(opts, "speed", 1.0))


func _process(delta: float) -> void:
	if not paused:
		feed_frame(delta)


func set_speed(value: float) -> void:
	speed = clampf(value, MIN_SPEED, MAX_SPEED)


## Turns one frame of real time into sim ticks. Returns how many ran.
func feed_frame(delta: float) -> int:
	if delta > MAX_FRAME_DELTA:
		dropped_seconds += delta
		return 0
	_accumulator += delta * speed
	var ticks := floori(_accumulator / TICK_INTERVAL)
	if ticks <= 0:
		return 0
	var step := TICK_INTERVAL
	if ticks > MAX_TICKS_PER_FRAME:
		step = _accumulator / MAX_TICKS_PER_FRAME
		ticks = MAX_TICKS_PER_FRAME
	for i: int in ticks:
		_step(step)
	_accumulator = maxf(0.0, _accumulator - step * ticks)
	return ticks


## Moves the world forward by `seconds` of sim time in `step`-sized ticks
## (tests and the balance sim). Returns the time advanced.
func advance_world(seconds: float, step: float = TICK_INTERVAL) -> float:
	var left := seconds
	while left > 0.0:
		var dt := minf(step, left)
		_step(dt)
		left -= dt
	return seconds


## The fixed advance order (technical design §6).
func _step(dt: float) -> void:
	sim_seconds += dt
	CreatureState.advance(dt)
	EggState.advance(dt)
	HabitatState.advance(dt)
	PeddlerState.advance(dt)
	sim_advanced.emit(dt)


func reset() -> void:
	sim_seconds = 0.0
	_accumulator = 0.0
	dropped_seconds = 0.0


func to_save() -> Dictionary:
	return {"sim_seconds": sim_seconds}


func from_save(d: Dictionary) -> void:
	sim_seconds = float(d.get("sim_seconds", 0.0))
	_accumulator = 0.0
