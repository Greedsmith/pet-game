class_name M0Panel
extends PanelContainer
## Debug panel on the strip: what the window reports about itself, plus
## switches for the things M0 compared and a sim-speed switch for testing
## growth. Shown with `-- --m0-panel`, or with `-- --debug` by right-clicking
## the ground.

const FONT_SIZE: int = 6
const REFRESH_SECONDS: float = 0.25
const FPS_STEPS: Array[int] = [0, 12, 20, 30, 60]
## Debug only (the player's setting is 0.5x/1x/2x, M7).
const SPEED_STEPS: Array[float] = [1.0, 60.0, 600.0]

var strip: Node2D

var _info: Label
var _outline_button: Button
var _focus_button: Button
var _fps_button: Button
var _speed_button: Button
var _refresh_timer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.07, 0.12, 0.88)
	style.border_color = Color(0.95, 0.85, 0.6, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(3)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	add_child(column)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", FONT_SIZE)
	_info.add_theme_constant_override("line_spacing", 0)
	column.add_child(_info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	column.add_child(row)
	_add_button(row, "Quit", _on_quit)
	_outline_button = _add_button(row, "Outline", _on_outline)
	_add_button(row, "Click-through", _on_click_through)
	_focus_button = _add_button(row, "", _on_focus)
	_fps_button = _add_button(row, "", _on_fps)
	_speed_button = _add_button(row, "", _on_speed)
	# Testing shortcuts for M2's economy.
	var cheats := HBoxContainer.new()
	cheats.add_theme_constant_override("separation", 2)
	column.add_child(cheats)
	_add_button(cheats, "Call the Peddler", func() -> void:
		if not PeddlerState.is_here():
			PeddlerState.arrive())
	_add_button(cheats, "+50 Gleam", func() -> void: EconomyState.add_gleam(50))
	_add_button(cheats, "Fill the pond", func() -> void:
		HabitatState.pond_fish = HabitatState.POND_CAP
		HabitatState.pond_changed.emit(HabitatState.pond_fish))
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


## Hidden, the panel costs nothing: report() asks the window system for its
## position and flags, which is a round trip to the X server.
func _on_visibility_changed() -> void:
	set_process(visible)
	if visible:
		_refresh()


func _process(delta: float) -> void:
	_refresh_timer += delta
	if _refresh_timer >= REFRESH_SECONDS:
		_refresh_timer = 0.0
		_refresh()


func _refresh() -> void:
	if _info == null:
		return
	var r := WindowManager.report()
	var pos: Array = r["actual_position"]
	var win_size: Array = r["actual_size"]
	var lines: Array[String] = [
		"%s · %s · Godot %s" % [r["driver"], r["renderer"], r["godot"]],
		"screen %s usable %s · scale %s · %s dpi → pixel ×%d" % [r["screen_size"], r["usable_rect"], r["screen_scale"], r["dpi"], r["pixel_scale"]],
		"window at %d,%d size %d×%d · on top %s · no-focus %s · focused %s" % [pos[0], pos[1], win_size[0], win_size[1], _yes(r["always_on_top"]), _yes(r["no_focus"]), _yes(r["focused"])],
		"click region %d pts (%d updates) · re-raised %d× · %d/%d fps" % [r["passthrough_points"], r["passthrough_updates"], WindowManager.on_top_reasserts, r["fps"], r["max_fps"]],
		"clicks: creatures %d, ground %d" % [strip.get("clicks_creature"), strip.get("clicks_ground")],
	]
	_info.text = "\n".join(lines)
	_outline_button.text = "Outline: %s" % ("on" if strip.get("show_outline") else "off")
	_focus_button.text = "Focus: %s" % ("takes" if WindowManager.is_focusable() else "never")
	_fps_button.text = "FPS: %s" % ("auto" if WindowManager.fps_pin == 0 else str(WindowManager.fps_pin))
	_speed_button.text = "Speed: %s×" % String.num(SimClock.speed)
	reset_size()


func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", FONT_SIZE)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _on_quit() -> void:
	SaveManager.quit_game()


func _on_outline() -> void:
	strip.set("show_outline", not strip.get("show_outline"))
	strip.queue_redraw()
	_refresh()


func _on_click_through() -> void:
	WindowManager.set_click_through(true)


func _on_focus() -> void:
	WindowManager.set_focusable(not WindowManager.is_focusable())
	_refresh()


func _on_speed() -> void:
	var i := SPEED_STEPS.find(SimClock.speed)
	SimClock.set_speed(SPEED_STEPS[(i + 1) % SPEED_STEPS.size()])
	_refresh()


func _on_fps() -> void:
	var i := FPS_STEPS.find(WindowManager.fps_pin)
	WindowManager.set_fps_pin(FPS_STEPS[(i + 1) % FPS_STEPS.size()])
	_refresh()


static func _yes(value: Variant) -> String:
	return "✓" if value else "✗"
