extends GutTest


func test_fast_sweep_hits_thin_segment_and_preserves_an_initial_contact() -> void:
	var a := _point(50, -3)
	var b := _point(50, 3)
	assert_almost_eq(RealmSweep.circle_segment(_point(0, 0), _point(100, 0), 1, a, b), 0.49, 1e-12)
	assert_eq(RealmSweep.circle_segment(_point(50, 0), _point(100, 0), 1, a, b), 0.0)
	assert_eq(RealmSweep.circle_segment(_point(0, 5), _point(100, 5), 1, a, b), RealmSweep.MISS)
	assert_almost_eq(RealmSweep.circle_segment(_point(0, 4), _point(100, 4), 1, a, b), 0.5, 1e-12)


func test_relative_motion_can_create_or_prevent_circle_contact() -> void:
	var start := _point(0, 0)
	var end := _point(20, 0)
	var target := _point(16, 0)
	assert_almost_eq(RealmSweep.moving_circles(start, end, 1, target, _point(6, 0), 1), 14.0 / 30.0, 1e-12)
	assert_eq(RealmSweep.moving_circles(start, end, 1, target, _point(36, 0), 1), RealmSweep.MISS)
	assert_eq(RealmSweep.moving_circles(start, end, 1, _point(1, 0), _point(21, 0), 1), 0.0)


func test_scalar_sweeps_preserve_order_and_contact_at_far_bound() -> void:
	var anchor := 1_000_000_000_000.0
	var start := _point(anchor, -anchor)
	var finish := _point(anchor + 64, -anchor)
	var first := RealmSweep.circle_segment(start, finish, 0.125,
		_point(anchor + 16, -anchor - 4), _point(anchor + 16, -anchor + 4))
	var second := RealmSweep.circle_segment(start, finish, 0.125,
		_point(anchor + 16.0009765625, -anchor - 4), _point(anchor + 16.0009765625, -anchor + 4))
	assert_almost_eq(first, 127.0 / 512.0, 1e-12)
	assert_almost_eq(second, 16257.0 / 65536.0, 1e-12)
	assert_lt(first, second)


func test_authored_polygon_bakes_once_into_a_far_realm_and_indexes_all_edges() -> void:
	var authored := CollisionPolygon2D.new()
	authored.polygon = PackedVector2Array([Vector2(0, -4), Vector2(0, 4), Vector2(1, 4), Vector2(1, -4)])
	authored.position = Vector2(0.125, 0)
	var far := 1_000_000_000_000.0
	var edges := RealmOutline.bake(authored.polygon, authored.transform, _point(far + 8, far))
	authored.free()
	assert_eq(edges.size(), 4)
	if edges.size() != 4:
		return
	var index := RealmSpatialIndex.new(&"module-seam")
	for id: int in edges.size():
		assert_true(index.register(&"baked-wall", id, edges[id].bounds))
	var candidates := index.query(RealmBounds.from_sweep(far, far, far + 16, far, 0))
	assert_eq(candidates.proxies.size(), 2)
	var first := RealmSweep.circle_segment(_point(far, far), _point(far + 16, far), 0,
		edges[0].first, edges[0].last)
	assert_almost_eq(first, 65.0 / 128.0, 1e-12)


func test_certified_circle_times_order_distinct_roots_with_the_same_rounded_time() -> void:
	var proof := RealmCircleTime.new()
	var n := float(1 << 48)
	var from := _point(0, 0)
	var to := _point(4 * n, 0)
	var first := proof.measure(from, to, 0, _point(n, 0), _point(3 * n - 1, 0), 0)
	var second := proof.measure(from, to, 0, _point(n + 1, 0), _point(3 * n - 2, 0), 0)
	var equal := proof.measure(from, to, 0, _point(2 * n, 0), _point(2 * n - 2, 0), 0)
	assert_eq(n / (2 * n + 1), (n + 1) / (2 * n + 3))
	assert_eq(first.outcome, RealmCircleTime.Result.HIT)
	assert_eq(second.outcome, RealmCircleTime.Result.HIT)
	assert_eq(first.earliest, second.earliest)
	assert_eq(first.latest, second.latest)
	assert_eq(first.order_against(second), RealmCircleTime.Order.BEFORE)
	assert_eq(second.order_against(first), RealmCircleTime.Order.AFTER)
	assert_eq(first.order_against(equal), RealmCircleTime.Order.SAME)


func test_circle_time_bounds_enclose_diagonal_contact_and_refine_tangency() -> void:
	var proof := RealmCircleTime.new()
	var from := _point(0, 0)
	var to := _point(8, 8)
	var center := _point(5, 5)
	var diagonal := proof.measure(from, to, 1, center, center, 0)
	var expected := (5.0 - 1.0 / sqrt(2.0)) / 8.0
	assert_eq(diagonal.outcome, RealmCircleTime.Result.HIT)
	assert_true(diagonal.earliest <= expected and expected <= diagonal.latest)
	assert_eq(diagonal.order_against(diagonal), RealmCircleTime.Order.SAME)
	var off_path := _point(5, -5)
	assert_eq(proof.measure(from, to, 1, off_path, off_path, 0).outcome, RealmCircleTime.Result.MISS)
	var tangent := _point(5, 1)
	var cardinal := proof.measure(from, _point(8, 0), 1, tangent, tangent, 0)
	assert_eq(cardinal.outcome, RealmCircleTime.Result.HIT)
	assert_true(cardinal.earliest <= 0.625 and cardinal.latest >= 0.625)
	var oblique := _point(2, 11)
	var refined := proof.measure(from, _point(12, 16), 5, oblique, oblique, 0)
	assert_eq(refined.outcome, RealmCircleTime.Result.HIT)
	assert_true(refined.earliest <= 0.5 and refined.latest >= 0.5)
	var same_time := _point(4, 5)
	var equal := proof.measure(from, _point(8, 0), 5, same_time, same_time, 0)
	assert_eq(refined.order_against(equal), RealmCircleTime.Order.SAME)
	var large_oblique := _point(2 * 65536, 11 * 65536)
	var large := proof.measure(from, _point(12 * 65536, 16 * 65536), 5 * 65536, large_oblique, large_oblique, 0)
	assert_eq(large.outcome, RealmCircleTime.Result.HIT)
	assert_eq(large.order_against(equal), RealmCircleTime.Order.SAME)
	assert_eq(proof.measure(center, from, 1, center, center, 0).earliest, 0.0)


func test_overlapping_irrational_and_segment_times_have_exact_order() -> void:
	var proof := RealmCircleTime.new()
	var scratch := PackedByteArray()
	scratch.resize(8)
	var from := _point(0, 0)
	var to := _point(8, 8)
	var center := _point(5, 5)
	var shifted := _point(RealmBounds.adjacent(5.0, true, scratch), 5)
	var first := proof.measure(from, to, 1, center, center, 0)
	var second := proof.measure(from, to, 1, shifted, shifted, 0)
	assert_eq(first.outcome, RealmCircleTime.Result.HIT)
	assert_eq(second.outcome, RealmCircleTime.Result.HIT)
	assert_true(first.latest >= second.earliest)
	assert_eq(first.order_against(second), RealmCircleTime.Order.BEFORE)
	assert_eq(second.order_against(first), RealmCircleTime.Order.AFTER)

	var diagonal_wall := proof.measure_segment(from, to, 1, _point(1, 9), _point(9, 1))
	var vertical_wall := proof.measure_segment(from, to, 1, _point(5, 2), _point(5, 8))
	assert_eq(diagonal_wall.outcome, RealmCircleTime.Result.HIT)
	assert_eq(diagonal_wall.order_against(first), RealmCircleTime.Order.SAME)
	assert_eq(vertical_wall.order_against(first), RealmCircleTime.Order.BEFORE)


func test_subinterval_contact_keeps_exact_time_against_an_independent_path() -> void:
	var proof := RealmCircleTime.new()
	var center := _point(7, 1)
	var local := proof.measure(_point(0, 0), _point(8, 0), 1, center, center, 1)
	var mapped := local.in_tick_interval(0.25, 0.75)
	var whole := proof.measure(_point(-4, 0), _point(12, 0), 1, center, center, 1)
	assert_not_null(mapped)
	if mapped == null:
		return
	assert_eq(mapped.order_against(whole), RealmCircleTime.Order.SAME)
	assert_eq(whole.order_against(mapped.copy()), RealmCircleTime.Order.SAME)
	var scratch := PackedByteArray()
	scratch.resize(8)
	var shifted := _point(RealmBounds.adjacent(7.0, true, scratch), 1)
	var later := proof.measure(_point(-4, 0), _point(12, 0), 1, shifted, shifted, 1)
	assert_eq(mapped.order_against(later), RealmCircleTime.Order.BEFORE)
	assert_null(local.in_tick_interval(0.75, 0.25))
	assert_null(local.in_tick_interval(NAN, 1.0))
	var ambiguous := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.4, 0.6)
	assert_null(ambiguous.in_tick_interval(0.25, 0.75))


func test_subinterval_respects_increasing_roots_and_exact_tick_edges() -> void:
	var bounds := RealmCircleTime.new()
	var origin := _point(0, 0)
	var target := _point(7, 1)
	var local := bounds.measure_expanding_front(origin, 4.0, 8.0, target, 0.0)
	var mapped := local.in_tick_interval(0.25, 0.75)
	var whole := bounds.measure_expanding_front(origin, 2.0, 10.0, target, 0.0)
	assert_not_null(mapped)
	if mapped != null:
		assert_eq(mapped.order_against(whole), RealmCircleTime.Order.SAME)
	var unit_end := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 1.0, 1.0)
	var tick_end := CombatInstant.at_contact(2, unit_end.in_tick_interval(0.25, 1.0))
	assert_not_null(tick_end)
	if tick_end != null:
		assert_eq(tick_end.order_against(CombatInstant.at_tick(3)), RealmCircleTime.Order.SAME)


func _point(x: float, y: float) -> RealmSweep.Point:
	return RealmSweep.Point.new(x, y)
