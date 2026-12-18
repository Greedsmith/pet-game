extends TestSuite
## Strip placement, pixel scale and the skyline click polygon (technical design §7).

const SIZE := Vector2(720, 80)
const GROUND := 58.0


func test_pixel_scale_from_screen_scale() -> void:
	check_eq(StripMath.auto_pixel_scale(2.0, 96, 2), 4, "Wayland 200% with 2× art")
	check_eq(StripMath.auto_pixel_scale(1.5, 96, 2), 4, "150% rounds up to 2")
	check_eq(StripMath.auto_pixel_scale(1.0, 96, 2), 2, "plain 1080p monitor")


func test_pixel_scale_from_dpi_when_x11_reports_1() -> void:
	check_eq(StripMath.auto_pixel_scale(1.0, 244, 2), 4, "2880×1800 13\" laptop (this machine)")
	check_eq(StripMath.auto_pixel_scale(1.0, 141, 2), 2, "1080p 15\" laptop stays 1×")
	check_eq(StripMath.auto_pixel_scale(1.0, 163, 2), 2, "4K 27\" stays 1×")
	check_eq(StripMath.auto_pixel_scale(1.0, 184, 2), 4, "4K 24\" counts as HiDPI")
	check_eq(StripMath.auto_pixel_scale(1.0, 0, 3), 3, "unknown DPI: just the zoom")
	check_eq(StripMath.auto_pixel_scale(1.0, 96, 0), 1, "zoom never below 1")


func test_strip_rect_bottom_full_width() -> void:
	var usable := Rect2i(0, 64, 2880, 1736)
	var r := StripMath.strip_rect(usable, "bottom", 80, 4, 1.0)
	check_eq(r, Rect2i(0, 1480, 2880, 320), "full width, sitting on the bottom of the usable area")


func test_strip_rect_top_half_width_centred_and_snapped() -> void:
	var usable := Rect2i(100, 30, 1921, 1050)
	var r := StripMath.strip_rect(usable, "top", 80, 2, 0.5)
	check_eq(r.size.x % 2, 0, "width is whole art pixels")
	check_eq(r.size.x, 960, "half of 1921, snapped down to a multiple of 2")
	check_eq(r.position.x, 100 + floori((1921 - 960) / 2.0), "centred")
	check_eq(r.position.y, 30, "top edge of the usable area")
	check_eq(r.size.y, 160, "80 art px × 2")


func test_strip_rect_never_taller_than_the_screen() -> void:
	var usable := Rect2i(0, 0, 800, 100)
	var r := StripMath.strip_rect(usable, "bottom", 80, 4, 1.0)
	check_eq(r.size.y, 100, "clamped to 25 rows × 4")
	check_eq(r.position.y, 0, "still inside the usable area")


func test_skyline_ground_only() -> void:
	var none: Array[Rect2] = []
	var poly := StripMath.skyline_polygon(SIZE, GROUND, none, 0.0)
	check_eq(poly, PackedVector2Array([Vector2(0, 80), Vector2(0, 58), Vector2(720, 58), Vector2(720, 80)]), "just the ground band")


func test_skyline_one_creature() -> void:
	var rects: Array[Rect2] = [Rect2(100, 40, 20, 20)]
	var poly := StripMath.skyline_polygon(SIZE, GROUND, rects, 0.0)
	check_eq(poly.size(), 8, "ground plus one raised block")
	check(_inside(poly, Vector2(110, 45)), "the creature receives clicks")
	check(_inside(poly, Vector2(400, 70)), "the ground receives clicks")
	check(not _inside(poly, Vector2(400, 30)), "empty sky passes clicks through")
	check(not _inside(poly, Vector2(130, 45)), "next to the creature passes through")


func test_skyline_margin_grows_blocks() -> void:
	var rects: Array[Rect2] = [Rect2(100, 40, 20, 20)]
	var poly := StripMath.skyline_polygon(SIZE, GROUND, rects, 2.0)
	check(_inside(poly, Vector2(121, 39)), "inside the margin")
	check(not _inside(poly, Vector2(123, 45)), "outside the margin")


func test_skyline_overlapping_and_touching_blocks() -> void:
	var rects: Array[Rect2] = [Rect2(100, 40, 20, 20), Rect2(110, 30, 20, 30), Rect2(130, 50, 10, 10)]
	var poly := StripMath.skyline_polygon(SIZE, GROUND, rects, 0.0)
	check(_inside(poly, Vector2(105, 45)), "first block")
	check(_inside(poly, Vector2(125, 35)), "taller block on top wins")
	check(_inside(poly, Vector2(135, 55)), "touching block")
	check(not _inside(poly, Vector2(105, 35)), "the lower block's top still passes through")
	check(_no_duplicate_points(poly), "no repeated points")


func test_skyline_flyer_gets_a_column() -> void:
	var rects: Array[Rect2] = [Rect2(300, 5, 14, 9)]
	var poly := StripMath.skyline_polygon(SIZE, GROUND, rects, 0.0)
	check(_inside(poly, Vector2(305, 8)), "the flyer receives clicks")
	check(_inside(poly, Vector2(305, 40)), "the column under it does too (one polygon)")
	check(not _inside(poly, Vector2(320, 40)), "beside the column passes through")


func test_skyline_clamps_to_the_window() -> void:
	var rects: Array[Rect2] = [Rect2(-10, 20, 30, 40), Rect2(710, -5, 30, 20), Rect2(400, 70, 10, 5)]
	var poly := StripMath.skyline_polygon(SIZE, GROUND, rects, 0.0)
	for p: Vector2 in poly:
		check(p.x >= 0.0 and p.x <= SIZE.x and p.y >= 0.0 and p.y <= SIZE.y, "point %s inside the window" % p)
	check_eq(poly[0], Vector2(0, 80), "starts bottom-left")
	check_eq(poly[1], Vector2(0, 20), "block on the left edge starts the outline")
	check_eq(poly[-1], Vector2(720, 80), "ends bottom-right")


func test_skyline_click_through_handle_only() -> void:
	var handle: Array[Rect2] = [Rect2(3, 65, 10, 12)]
	var poly := StripMath.skyline_polygon(SIZE, SIZE.y, handle, 0.0)
	check(_inside(poly, Vector2(8, 70)), "the handle receives clicks")
	check(not _inside(poly, Vector2(400, 70)), "the ground passes clicks through")
	check(not _inside(poly, Vector2(1, 70)), "left of the handle passes through")


func test_to_physical_scales_points() -> void:
	var pts := PackedVector2Array([Vector2(1, 2), Vector2(720, 80)])
	check_eq(StripMath.to_physical(pts, 4), PackedVector2Array([Vector2(4, 8), Vector2(2880, 320)]), "×4")


func _inside(poly: PackedVector2Array, p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, poly)


func _no_duplicate_points(poly: PackedVector2Array) -> bool:
	for i: int in range(1, poly.size()):
		if poly[i].is_equal_approx(poly[i - 1]):
			return false
	return true


func test_skyline_grid_snaps_outwards_and_stays_stable() -> void:
	var a: Array[Rect2] = [Rect2(98, 41, 18, 17)]  # x 98..116, top 41
	var poly := StripMath.skyline_polygon(SIZE, GROUND, a, 0.0, 8.0)
	check(_inside(poly, Vector2(96.5, 45)), "block grows left to the grid line at 96")
	check(_inside(poly, Vector2(119.5, 45)), "and right to 120")
	check(_inside(poly, Vector2(110, 40.5)), "and up to 40")
	check(not _inside(poly, Vector2(121, 45)), "but no further than the grid line")
	var moved: Array[Rect2] = [Rect2(100, 41, 18, 17)]
	check_eq(StripMath.skyline_polygon(SIZE, GROUND, moved, 0.0, 8.0), poly, "a 2 px step inside the grid cell doesn't change the polygon")
	var crossed: Array[Rect2] = [Rect2(103, 41, 18, 17)]
	check(StripMath.skyline_polygon(SIZE, GROUND, crossed, 0.0, 8.0) != poly, "crossing a grid line does")
