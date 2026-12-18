extends Node
## The world around the Sanctuary (technical design §6). For now just day and
## night, read from your computer's clock (the default day/night source); the
## moon, seasons, weather and festivals come later. Nothing here is saved:
## the real clock is only read while the game is open.
##
## `-- --night=on` or `--night=off` pins it (testing); tests set `pinned`.

signal day_phase_changed(night: bool)

## Night runs from this hour to MORNING_HOUR, local time.
const NIGHT_HOUR: int = 21
const MORNING_HOUR: int = 6
const CHECK_SECONDS: float = 30.0

## -1 follows the clock; 0 pins day, 1 pins night.
var pinned: int = -1
var _night: bool = false
var _check_left: float = 0.0


func _ready() -> void:
	var option := CmdArgs.get_string(CmdArgs.parse(OS.get_cmdline_user_args()), "night", "")
	if option == "on":
		pinned = 1
	elif option == "off":
		pinned = 0
	_night = _clock_says_night()


func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS
	var now := is_night()
	if now != _night:
		_night = now
		day_phase_changed.emit(now)


func is_night() -> bool:
	if pinned >= 0:
		return pinned == 1
	return _clock_says_night()


func _clock_says_night() -> bool:
	var hour: int = Time.get_datetime_dict_from_system().get("hour", 12)
	return hour >= NIGHT_HOUR or hour < MORNING_HOUR
