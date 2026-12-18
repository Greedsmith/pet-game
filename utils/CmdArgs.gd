class_name CmdArgs
extends RefCounted
## Reads the game's own command-line options: everything after `--` on the
## Godot command line, as `--key=value` or a bare `--flag`.


static func parse(args: PackedStringArray) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for arg: String in args:
		if not arg.begins_with("--") or arg.length() <= 2:
			continue
		var body := arg.substr(2)
		var eq := body.find("=")
		if eq == -1:
			out[body] = ""
		else:
			out[body.substr(0, eq)] = body.substr(eq + 1)
	return out


static func get_int(opts: Dictionary[String, String], key: String, fallback: int) -> int:
	var text: String = opts.get(key, "")
	return text.to_int() if text.is_valid_int() else fallback


static func get_float(opts: Dictionary[String, String], key: String, fallback: float) -> float:
	var text: String = opts.get(key, "")
	return text.to_float() if text.is_valid_float() else fallback


static func get_string(opts: Dictionary[String, String], key: String, fallback: String) -> String:
	var text: String = opts.get(key, "")
	return text if text != "" else fallback
