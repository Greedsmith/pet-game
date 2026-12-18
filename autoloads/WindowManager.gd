extends Node
## Places and looks after the desktop strip window (technical design §7):
## monitor placement, pixel scale, the click-through polygon, always-on-top,
## keyboard focus and the frame-rate policy. Does nothing when headless.
##
## Until SettingsState exists (M1+), options come from the command line, after `--`:
##   --scale=N          physical pixels per art pixel (default: from the screen)
##   --zoom=N           art zoom on top of the screen's own scale (default 2)
##   --height=N         strip height in art pixels (default 96: the bar plus
##                      the focus panel rising above it)
##   --name-tags=hover  creatures' name tags only on hover (default: always)
##   --width=F          strip width as a fraction of the monitor (default 1.0)
##   --edge=top|bottom  which edge of the monitor (default bottom)
##   --screen=N         monitor index (default: the primary monitor)
##   --fps=N            pin the frame cap instead of the active/idle policy
##   --vsync=off        turn V-Sync off (M0 comparison)
##   --low-cpu          Godot's low-processor mode: redraw only when something changed
##   --focus            let the strip take keyboard focus when clicked
##   --no-passthrough   receive clicks everywhere (for comparison)
##   --windowed         fallback mode: a normal decorated window, not on top
##   --m0-report=S      print one "M0_REPORT {json}" line after S seconds
##   --m0-screenshot=P  save the strip's own rendering as PNG to P after 3 s
##   --m0-panel         open the M0 diagnostics panel at startup

signal layout_changed
signal strip_mode_changed(click_through: bool)

const DEFAULT_HEIGHT_ART: int = 96
const DEFAULT_ZOOM: int = 2
const FPS_ACTIVE: int = 30
## M0: 12 instead of 20 saves about a fifth of the CPU; pixel art animates at 6–12 fps.
const FPS_IDLE: int = 12
## Mutter keeps the flag, but some setups drop it after clicks (§7.3).
const REASSERT_ON_TOP_SECONDS: float = 30.0
## Monitors can change (docking, resolution); re-check placement this often.
const RELAYOUT_CHECK_SECONDS: float = 10.0
## The strip has no dock or Alt-Tab entry, so if something minimises, maximises
## or moves it, nothing could bring it back. M0: you saw it vanish once. The
## guard puts it back; it's a round trip to the X server, so not every frame.
const GUARD_SECONDS: float = 3.0
## Extra art pixels around clickable things, so edges aren't fiddly.
const PASSTHROUGH_MARGIN: float = 1.0
## Clickable blocks snap outwards to this grid (art pixels). M0 measured each
## polygon change as costly (~4% of a core at 10 changes a second), so the
## polygon should only change when a creature crosses a grid line.
const PASSTHROUGH_GRID: float = 8.0
const X11_HELPER_META: StringName = &"mythos_x11"
## --m0-screenshot=PATH --shot-every=S saves PATH_001.png.. up to this many.
const MAX_SHOTS: int = 60
## Keyboard focus requests for the game's other windows (the Journal), sent
## through the Linux helper (native/src/mythos_x11.c). GNOME Wayland refuses
## TAKE while a Wayland app has focus; ALLOW (focus comes with the next click)
## is what works there, set while the pointer is over something to type into.
enum UiFocus { NONE = 0, TAKE = 1, RAISE = 2, ALLOW = 3 }

var enabled: bool = false
var windowed: bool = false
var passthrough_enabled: bool = true
var click_through: bool = false
var fps_pin: int = 0
var pixel_scale: int = DEFAULT_ZOOM
## The screen's own scale (pixel_scale without the art zoom), for UI windows.
var ui_scale: int = 1
var virtual_size: Vector2i = Vector2i(720, DEFAULT_HEIGHT_ART)
var strip_rect: Rect2i = Rect2i()
var options: Dictionary[String, String] = {}

## Diagnostics shown in the M0 panel and the report.
var virtual_polygon: PackedVector2Array = PackedVector2Array()
var passthrough_updates: int = 0
var on_top_reasserts: int = 0
var relayouts: int = 0
var guard_restores: int = 0

var _physical_polygon: PackedVector2Array = PackedVector2Array()
var _mouse_inside: bool = false
## The helper's Callable(x11_window_id, mode) -> bool; invalid without it.
var _x11_helper: Callable = Callable()
var _ui_window_open: bool = false
var _reassert_timer: float = 0.0
var _relayout_timer: float = 0.0
var _guard_timer: float = 0.0
var _last_relayout_msec: int = 0
var _screen_signature: String = ""


func _ready() -> void:
	options = CmdArgs.parse(OS.get_cmdline_user_args())
	if Engine.has_meta(X11_HELPER_META):
		_x11_helper = Engine.get_meta(X11_HELPER_META)
	enabled = DisplayServer.get_name() != "headless"
	if not enabled:
		set_process(false)
		return
	windowed = options.has("windowed")
	passthrough_enabled = not windowed and not options.has("no-passthrough")
	fps_pin = CmdArgs.get_int(options, "fps", 0)
	if CmdArgs.get_string(options, "vsync", "on") == "off":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	OS.low_processor_usage_mode = options.has("low-cpu")
	var win := get_window()
	win.title = "Mytho's Nest"
	if windowed:
		win.borderless = false
		win.always_on_top = false
		win.transparent = false
		get_viewport().transparent_bg = false
	else:
		win.set_flag(Window.FLAG_NO_FOCUS, not options.has("focus"))
		win.set_flag(Window.FLAG_MINIMIZE_DISABLED, true)
		win.set_flag(Window.FLAG_MAXIMIZE_DISABLED, true)
	win.mouse_entered.connect(_on_mouse_entered)
	win.mouse_exited.connect(_on_mouse_exited)
	win.focus_exited.connect(reassert_on_top)
	win.focus_entered.connect(guard_window)
	relayout()
	_apply_fps()
	_schedule_m0_outputs()


func _process(delta: float) -> void:
	_reassert_timer += delta
	if _reassert_timer >= REASSERT_ON_TOP_SECONDS:
		_reassert_timer = 0.0
		reassert_on_top()
	_guard_timer += delta
	if _guard_timer >= GUARD_SECONDS:
		_guard_timer = 0.0
		guard_window()
	_relayout_timer += delta
	if _relayout_timer >= RELAYOUT_CHECK_SECONDS:
		_relayout_timer = 0.0
		if _current_screen_signature() != _screen_signature:
			relayout()


## Recomputes the pixel scale and the strip's place on its monitor.
func relayout() -> void:
	var screen := _target_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var forced_scale := CmdArgs.get_int(options, "scale", 0)
	if forced_scale > 0:
		pixel_scale = forced_scale
	else:
		pixel_scale = StripMath.auto_pixel_scale(
			DisplayServer.screen_get_scale(screen),
			DisplayServer.screen_get_dpi(screen),
			CmdArgs.get_int(options, "zoom", DEFAULT_ZOOM))
	ui_scale = maxi(1, pixel_scale / maxi(1, CmdArgs.get_int(options, "zoom", DEFAULT_ZOOM)))
	strip_rect = StripMath.strip_rect(
		usable,
		CmdArgs.get_string(options, "edge", "bottom"),
		CmdArgs.get_int(options, "height", DEFAULT_HEIGHT_ART),
		pixel_scale,
		CmdArgs.get_float(options, "width", 1.0))
	virtual_size = Vector2i(floori(strip_rect.size.x / float(pixel_scale)), floori(strip_rect.size.y / float(pixel_scale)))
	var win := get_window()
	win.content_scale_size = virtual_size
	win.size = strip_rect.size
	win.position = strip_rect.position
	_physical_polygon = PackedVector2Array()
	_screen_signature = _current_screen_signature()
	_last_relayout_msec = Time.get_ticks_msec()
	relayouts += 1
	layout_changed.emit()


## Called by the strip about 10 times a second with everything clickable, in
## art pixels. Only talks to the OS when the polygon actually changed.
func update_passthrough(ground_top: float, rects: Array[Rect2], handle: Rect2) -> void:
	if not enabled or not passthrough_enabled:
		return
	var size := Vector2(virtual_size)
	if click_through:
		var only_handle: Array[Rect2] = [handle]
		virtual_polygon = StripMath.skyline_polygon(size, size.y, only_handle, PASSTHROUGH_MARGIN)
	else:
		var all_rects: Array[Rect2] = rects.duplicate()
		all_rects.append(handle)
		virtual_polygon = StripMath.skyline_polygon(size, ground_top, all_rects, PASSTHROUGH_MARGIN, PASSTHROUGH_GRID)
	var physical := StripMath.to_physical(virtual_polygon, pixel_scale)
	if physical == _physical_polygon:
		return
	_physical_polygon = physical
	passthrough_updates += 1
	DisplayServer.window_set_mouse_passthrough(physical)


func set_click_through(value: bool) -> void:
	if value == click_through:
		return
	click_through = value
	strip_mode_changed.emit(click_through)


func set_focusable(value: bool) -> void:
	if enabled and not windowed:
		get_window().set_flag(Window.FLAG_NO_FOCUS, not value)


func is_focusable() -> bool:
	return not get_window().get_flag(Window.FLAG_NO_FOCUS)


## True while the pointer is over the strip's clickable area (X11 reports
## leaving it when the pointer moves onto a click-through part).
func is_mouse_inside() -> bool:
	return _mouse_inside


## True when the Linux helper is loaded: then the game's windows never take
## keyboard focus unless asked (set_ui_focus).
func has_window_helper() -> bool:
	return _x11_helper.is_valid()


## Asks the window manager, through the helper, to keep keyboard focus away
## from `window` (NONE), to give it focus now (TAKE), to raise it without
## focus (RAISE), or to let the next click focus it (ALLOW). False if there's
## no helper or the window isn't open.
func set_ui_focus(window: Window, mode: UiFocus) -> bool:
	if not _x11_helper.is_valid() or window.get_window_id() == DisplayServer.INVALID_WINDOW_ID:
		return false
	var native_id := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE, window.get_window_id())
	return bool(_x11_helper.call(native_id, int(mode)))


## A UI window (the Journal) runs at the active frame rate while it's open.
func set_ui_window_open(value: bool) -> void:
	_ui_window_open = value
	_apply_fps()


## 0 = the active/idle policy; anything else pins the cap.
func set_fps_pin(value: int) -> void:
	fps_pin = value
	_apply_fps()


## Undoes anything that would lose the strip: minimised, maximised or
## fullscreen, or moved or resized away from its place.
func guard_window() -> void:
	if not enabled or windowed or Time.get_ticks_msec() - _last_relayout_msec < 2000:
		return
	var what: Array[String] = []
	var mode := DisplayServer.window_get_mode()
	if mode != DisplayServer.WINDOW_MODE_WINDOWED:
		what.append("mode %d" % mode)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		# On GNOME/X11, set_mode alone doesn't un-minimise (M0); an activation
		# request (_NET_ACTIVE_WINDOW) does.
		DisplayServer.window_move_to_foreground()
	var pos := DisplayServer.window_get_position()
	var size := DisplayServer.window_get_size()
	if pos != strip_rect.position or size != strip_rect.size:
		what.append("rect %s %s" % [pos, size])
		DisplayServer.window_set_size(strip_rect.size)
		DisplayServer.window_set_position(strip_rect.position)
	if not what.is_empty():
		guard_restores += 1
		print("WindowManager: put the strip back (%s)" % ", ".join(what))
		reassert_on_top()


func reassert_on_top() -> void:
	if not enabled or windowed:
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	on_top_reasserts += 1


## Everything M0 needs to know about the window, as JSON-friendly values.
func report() -> Dictionary:
	var screen := DisplayServer.window_get_current_screen()
	return {
		"godot": Engine.get_version_info()["string"],
		"driver": DisplayServer.get_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": "%s / %s" % [RenderingServer.get_video_adapter_vendor(), RenderingServer.get_video_adapter_name()],
		"screen": screen,
		"screen_count": DisplayServer.get_screen_count(),
		"screen_size": _vec(DisplayServer.screen_get_size(screen)),
		"usable_rect": _rect(DisplayServer.screen_get_usable_rect(screen)),
		"screen_scale": DisplayServer.screen_get_scale(screen),
		"dpi": DisplayServer.screen_get_dpi(screen),
		"pixel_scale": pixel_scale,
		"virtual_size": _vec(virtual_size),
		"requested_rect": _rect(strip_rect),
		"actual_position": _vec(DisplayServer.window_get_position()),
		"actual_size": _vec(DisplayServer.window_get_size()),
		"always_on_top": DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP),
		"no_focus": DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS),
		"transparent": DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_TRANSPARENT),
		"borderless": DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS),
		"windowed_mode": windowed,
		"passthrough": passthrough_enabled,
		"passthrough_points": _physical_polygon.size(),
		"passthrough_updates": passthrough_updates,
		"guard_restores": guard_restores,
		"minimize_disabled": DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_MINIMIZE_DISABLED),
		"maximize_disabled": DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_MAXIMIZE_DISABLED),
		"fps": Engine.get_frames_per_second(),
		"max_fps": Engine.max_fps,
		"vsync": DisplayServer.window_get_vsync_mode(),
		"low_cpu": OS.low_processor_usage_mode,
		"focused": get_window().has_focus(),
	}


func _on_mouse_entered() -> void:
	_mouse_inside = true
	_apply_fps()


func _on_mouse_exited() -> void:
	_mouse_inside = false
	_apply_fps()


func _apply_fps() -> void:
	if fps_pin > 0:
		Engine.max_fps = fps_pin
	else:
		Engine.max_fps = FPS_ACTIVE if _mouse_inside or _ui_window_open else FPS_IDLE


func _target_screen() -> int:
	var wanted := CmdArgs.get_int(options, "screen", -1)
	if wanted >= 0 and wanted < DisplayServer.get_screen_count():
		return wanted
	return DisplayServer.get_primary_screen()


func _current_screen_signature() -> String:
	var screen := _target_screen()
	return "%d|%s|%s|%d" % [
		DisplayServer.get_screen_count(),
		DisplayServer.screen_get_usable_rect(screen),
		DisplayServer.screen_get_scale(screen),
		DisplayServer.screen_get_dpi(screen),
	]


func _schedule_m0_outputs() -> void:
	var report_after := CmdArgs.get_float(options, "m0-report", -1.0)
	if report_after >= 0.0:
		get_tree().create_timer(report_after).timeout.connect(_print_report)
	var shot_path := CmdArgs.get_string(options, "m0-screenshot", "")
	var every := CmdArgs.get_float(options, "shot-every", 0.0)
	if shot_path != "" and every > 0.0:
		var timer := Timer.new()
		timer.wait_time = every
		timer.autostart = true
		add_child(timer)
		var shots: Array[int] = [0]
		timer.timeout.connect(func() -> void:
			shots[0] += 1
			_save_screenshot("%s_%03d.png" % [shot_path.trim_suffix(".png"), shots[0]])
			if shots[0] >= MAX_SHOTS:
				timer.stop())
	elif shot_path != "":
		get_tree().create_timer(3.0).timeout.connect(_save_screenshot.bind(shot_path))


func _print_report() -> void:
	print("M0_REPORT " + JSON.stringify(report()))


## Saves the strip, plus `<path>_<window>.png` for every other open window.
func _save_screenshot(path: String) -> void:
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("M0_SCREENSHOT %s %s" % [path, error_string(err)])
	for node: Node in get_tree().root.find_children("*", "Window", true, false):
		var win := node as Window
		if win.visible:
			var extra := "%s_%s.png" % [path.trim_suffix(".png"), win.name.to_snake_case()]
			win.get_texture().get_image().save_png(extra)


static func _vec(v: Vector2i) -> Array[int]:
	return [v.x, v.y]


static func _rect(r: Rect2i) -> Array[int]:
	return [r.position.x, r.position.y, r.size.x, r.size.y]
