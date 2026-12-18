class_name StripMath
extends RefCounted
## Pure functions for the desktop strip (technical design §7): where the window
## goes, how big a pixel is, and the "skyline" polygon that receives clicks.
## No nodes, so tests/suites/test_10_strip_math.gd covers all of it headless.

## Physical screen pixels per 96 DPI step. GNOME at 200% reports ~192–250 DPI.
const BASE_DPI: float = 96.0


## How many physical pixels one art pixel takes. `screen_scale` is what the
## display server reports (1.0 on X11, real values on Wayland and macOS);
## when it says 1.0, the monitor's DPI decides whether it's a HiDPI screen.
## `zoom` is the art zoom on top of that (2 = the design's "2× pixel art").
static func auto_pixel_scale(screen_scale: float, dpi: int, zoom: int) -> int:
	var hidpi := 1
	if screen_scale > 1.01:
		hidpi = maxi(1, roundi(screen_scale))
	elif dpi > 0:
		hidpi = maxi(1, floori(dpi / BASE_DPI + 0.25))
	return hidpi * maxi(1, zoom)


## The strip's window rectangle in physical pixels, inside the monitor's usable
## area (which leaves out top bars and docks that reserve space).
## The width is snapped to whole art pixels and centred.
static func strip_rect(usable: Rect2i, edge: String, height_art: int, pixel_scale: int, width_fraction: float) -> Rect2i:
	var scale := maxi(1, pixel_scale)
	var rows := clampi(height_art, 1, maxi(1, floori(usable.size.y / float(scale))))
	var h := rows * scale
	var fraction := clampf(width_fraction, 0.0, 1.0)
	var w := maxi(scale, floori(usable.size.x * fraction / scale) * scale)
	var x := usable.position.x + floori((usable.size.x - w) / 2.0)
	var y := usable.position.y if edge == "top" else usable.end.y - h
	return Rect2i(x, y, w, h)


## The single polygon that receives clicks, in art pixels: the ground band
## (from `ground_top` down) plus a raised block over every rect in `rects`,
## traced as one skyline outline. A rect floating in the sky gets a column down
## to the ground, so the result is always one polygon (an OS requirement).
## Everything outside it passes clicks through to the apps underneath.
## `grid` > 0 snaps every block outwards to that many art pixels, so a creature
## walking a pixel at a time only changes the polygon when it crosses a grid
## line. Each change is a round trip to the X server and the compositor.
static func skyline_polygon(size: Vector2, ground_top: float, rects: Array[Rect2], margin: float, grid: float = 0.0) -> PackedVector2Array:
	var w := size.x
	var h := size.y
	var ground := clampf(ground_top, 0.0, h)
	var spans: Array[Vector3] = []  # x0, x1, top
	var xs: Array[float] = [0.0, w]
	for r: Rect2 in rects:
		var x0 := clampf(_snap_down(r.position.x - margin, grid), 0.0, w)
		var x1 := clampf(_snap_up(r.end.x + margin, grid), 0.0, w)
		var top := clampf(_snap_down(r.position.y - margin, grid), 0.0, h)
		if x1 <= x0 or top >= ground:
			continue
		spans.append(Vector3(x0, x1, top))
		xs.append(x0)
		xs.append(x1)
	xs.sort()
	var cuts: Array[float] = []
	for x: float in xs:
		if cuts.is_empty() or x > cuts[-1]:
			cuts.append(x)
	var tops: Array[float] = []
	for i: int in cuts.size() - 1:
		var top := ground
		for s: Vector3 in spans:
			if s.x <= cuts[i] and s.y >= cuts[i + 1]:
				top = minf(top, s.z)
		tops.append(top)
	var pts := PackedVector2Array()
	_add_point(pts, Vector2(0.0, h))
	var current := tops[0] if not tops.is_empty() else ground
	_add_point(pts, Vector2(0.0, current))
	for i: int in range(1, tops.size()):
		if tops[i] != current:
			_add_point(pts, Vector2(cuts[i], current))
			_add_point(pts, Vector2(cuts[i], tops[i]))
			current = tops[i]
	_add_point(pts, Vector2(w, current))
	_add_point(pts, Vector2(w, h))
	return pts


## Art-pixel polygon to window (physical) pixels.
static func to_physical(points: PackedVector2Array, pixel_scale: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(points.size())
	for i: int in points.size():
		out[i] = points[i] * float(pixel_scale)
	return out


static func _snap_down(v: float, grid: float) -> float:
	return floorf(v / grid) * grid if grid > 0.0 else v


static func _snap_up(v: float, grid: float) -> float:
	return ceilf(v / grid) * grid if grid > 0.0 else v


static func _add_point(pts: PackedVector2Array, p: Vector2) -> void:
	if pts.is_empty() or not pts[-1].is_equal_approx(p):
		pts.append(p)
