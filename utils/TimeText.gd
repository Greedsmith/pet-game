class_name TimeText
extends RefCounted
## Short, friendly durations for players: "45 s", "12 min", "2 h 5 min".


static func duration(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	if s < 60:
		return "%d s" % s
	var minutes := ceili(s / 60.0)
	if minutes < 60:
		return "%d min" % minutes
	var hours := minutes / 60
	var rest := minutes % 60
	if hours >= 10 or rest == 0:
		return "%d h" % roundi(minutes / 60.0)
	return "%d h %d min" % [hours, rest]
