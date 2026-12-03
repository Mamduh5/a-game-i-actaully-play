extends GutTest

const BODY := 1
const BLOCKER := 2


func test_warhammer_front_orders_exact_arrivals_and_excludes_spent_interior() -> void:
	var center := RealmSweep.Point.new(0, 0)
	var geometry := RealmGeometry.new(&"outer")
	assert_true(geometry.add_circle(&"four", 0, RealmSweep.Point.new(36, 0), 2, BODY))
	assert_true(geometry.add_circle(&"three-b", 0, RealmSweep.Point.new(28, 21), 2, BODY))
	assert_true(geometry.add_circle(&"three-a", 0, RealmSweep.Point.new(21, 28), 2, BODY))
	assert_true(geometry.add_circle(&"behind", 0, RealmSweep.Point.new(26, 0), 3, BODY))
	assert_true(geometry.add_circle(&"start", 0, RealmSweep.Point.new(27, 0), 3, BODY))
	assert_true(geometry.add_circle(&"end", 0, RealmSweep.Point.new(42, 0), 2, BODY))
	assert_true(geometry.add_circle(&"outside", 0, RealmSweep.Point.new(44, 0), 3, BODY))
	var front := geometry.certify_expanding_front(&"outer", center, 30, 40, BODY, &"")
	assert_true(front.unresolved.is_empty())
	var ids: Array[StringName] = []
	for contact: RealmGeometry.Contact in front.contacts:
		ids.append(contact.entity)
	assert_eq(ids, [&"start", &"three-a", &"three-b", &"four", &"end"])
	if ids.size() != 5:
		return
	var straight := RealmCircleTime.new().measure(center, RealmSweep.Point.new(10, 0), 0,
		RealmSweep.Point.new(4, 0), RealmSweep.Point.new(4, 0), 1)
	assert_eq(front.contacts[1].proof.order_against(straight), RealmCircleTime.Order.SAME)
	assert_eq(straight.order_against(front.contacts[1].proof), RealmCircleTime.Order.SAME)
	assert_eq(front.contacts[3].proof.order_against(straight), RealmCircleTime.Order.AFTER)
	assert_eq(straight.order_against(front.contacts[3].proof), RealmCircleTime.Order.BEFORE)
	assert_eq(CombatInstant.at_contact(7, front.contacts[4].proof).tick, 8)
	assert_eq(front.contacts[0].time, 0.0)


func test_staged_body_contact_checks_departure_in_the_receivers_frame() -> void:
	var geometry := RealmGeometry.new(&"outer")
	assert_true(geometry.add_circle(&"mover", 0, RealmSweep.Point.new(0, 0), 2.0, BODY))
	assert_true(geometry.add_circle(&"receiver", 0, RealmSweep.Point.new(4, 0), 2.0, BODY))
	assert_true(geometry.stage_circle_motion(&"mover", 0, RealmSweep.Point.new(2, 0)))
	for finish: int in [5, 6, 7]:
		assert_true(geometry.stage_circle_motion(&"receiver", 0, RealmSweep.Point.new(finish, 0)))
		var result := geometry.certify_staged_body(&"mover", BODY)
		assert_not_null(result)
		if result == null:
			return
		assert_true(result.unresolved.is_empty())
		assert_eq(result.contacts.size(), 0 if finish == 7 else 1)
		if result.contacts.size() == 1:
			assert_eq(result.contacts[0].proof.latest, 0.0)


func test_next_sweep_observes_committed_pose_and_removed_blocker() -> void:
	var geometry := RealmGeometry.new(&"outer")
	var initial_center := RealmSweep.Point.new(6.0, 0.0)
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(2.0, -2.0)
	wall.last = RealmSweep.Point.new(2.0, 2.0)
	assert_true(geometry.add_circle(&"target", 0, initial_center, 0.5, BODY))
	assert_true(geometry.add_segment(&"door", 0, wall, BLOCKER, false))
	assert_true(geometry.add_segment(&"fixed", 0, wall, BLOCKER, true))

	initial_center.y = 10.0
	wall.first.x = 100.0
	var start := RealmSweep.Point.new(0.0, 0.0)
	var finish := RealmSweep.Point.new(6.0, 0.0)
	var captured := geometry.sweep_circle(&"outer", start, finish, 0.5, BODY | BLOCKER)
	assert_eq(captured.revision, 3)
	assert_eq(captured.contacts.size(), 3)
	var blockers := geometry.sweep_circle(&"outer", start, finish, 0.5, BLOCKER)
	assert_eq(blockers.contacts.size(), 2)
	for contact: RealmGeometry.Contact in blockers.contacts:
		assert_almost_eq(contact.time, 0.25, 1e-14)
	assert_null(geometry.sweep_circle(&"inner", start, finish, 0.5, BODY | BLOCKER))
	assert_false(geometry.remove_mutable(&"fixed", 0))
	assert_false(geometry.commit_circle_pose(&"target", 0, RealmSweep.Point.new(INF, 0.0)))
	assert_eq(geometry.revision, 3)

	assert_true(geometry.commit_circle_pose(&"target", 0, RealmSweep.Point.new(6.0, 4.0)))
	assert_true(geometry.remove_mutable(&"door", 0))
	var next := geometry.sweep_circle(&"outer", start, finish, 0.5, BODY | BLOCKER)
	assert_eq(next.revision, 5)
	assert_eq(next.contacts.size(), 1)
	assert_eq(next.contacts[0].entity, &"fixed")
	assert_eq(captured.contacts.size(), 3)
	var snapshot := geometry.circle_center(&"target", 0)
	snapshot.y = 20.0
	assert_eq(geometry.circle_center(&"target", 0).y, 4.0)


func test_moving_target_is_indexed_across_the_path_until_commit_or_displacement() -> void:
	var geometry := RealmGeometry.new(&"outer")
	var bottom := RealmSweep.Point.new(0.0, 250.0)
	var top := RealmSweep.Point.new(0.0, -250.0)
	var left := RealmSweep.Point.new(-250.0, 0.0)
	var right := RealmSweep.Point.new(250.0, 0.0)
	assert_true(geometry.add_circle(&"crossing", 0, top, 1.0, BODY))
	assert_eq(geometry.sweep_circle(&"outer", left, right, 1.0, BODY).contacts.size(), 0)
	assert_true(geometry.stage_circle_motion(&"crossing", 0, bottom))
	assert_eq(geometry.circle_center(&"crossing", 0).y, -250.0)
	var swept := geometry.sweep_circle(&"outer", left, right, 1.0, BODY)
	assert_eq(swept.contacts.size(), 1)
	assert_almost_eq(swept.contacts[0].time, 0.5 - 2.0 / sqrt(500000.0), 1e-14)
	assert_true(geometry.commit_circle_motion(&"crossing", 0))
	assert_eq(geometry.circle_center(&"crossing", 0).y, 250.0)
	assert_eq(geometry.sweep_circle(&"outer", left, right, 1.0, BODY).contacts.size(), 0)
	assert_true(geometry.stage_circle_motion(&"crossing", 0, top))
	assert_true(geometry.commit_circle_pose(&"crossing", 0, right))
	assert_false(geometry.commit_circle_motion(&"crossing", 0))
	var displaced := geometry.sweep_circle(&"outer", left, right, 1.0, BODY)
	assert_eq(displaced.contacts.size(), 1)
	assert_almost_eq(displaced.contacts[0].time, 0.996, 1e-14)


func test_resampled_movable_suffix_replaces_the_provisional_contact_order() -> void:
	var geometry := RealmGeometry.new(&"outer")
	assert_true(geometry.add_circle(&"moving", 0, RealmSweep.Point.new(10, 0), 2.0, BODY))
	assert_true(geometry.add_circle(&"other_lane", 0, RealmSweep.Point.new(10, 20), 2.0, BODY))
	var from := RealmSweep.Point.new(0, 0)
	var approach := RealmSweep.Point.new(10, 0)
	var frozen := geometry.certify_circle_sweep(&"outer", from, approach, 2.0, BODY)
	assert_eq(frozen.contacts.size(), 1)
	assert_almost_eq(frozen.contacts[0].proof.earliest, 3.0 / 5.0, 1e-15)
	assert_true(geometry.stage_circle_motion(&"moving", 0, RealmSweep.Point.new(8, 0)))
	var closing := geometry.certify_circle_sweep(&"outer", from, approach, 2.0, BODY)
	assert_eq(closing.contacts.size(), 1)
	var half := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.5, 0.5)
	assert_eq(closing.contacts[0].proof.order_against(half), RealmCircleTime.Order.SAME)

	var finish := RealmSweep.Point.new(8, 0)
	var provisional := geometry.certify_circle_sweep(&"outer", from, finish, 2.0, BODY)
	var independent := geometry.certify_circle_sweep(&"outer", RealmSweep.Point.new(0, 20),
		RealmSweep.Point.new(8, 20), 2.0, BODY)
	assert_eq(provisional.contacts.size(), 1)
	assert_eq(independent.contacts.size(), 1)
	var old_contact := provisional.contacts[0].proof
	var other_contact := independent.contacts[0].proof
	assert_almost_eq(old_contact.earliest, 3.0 / 5.0, 1e-15)
	var three_quarters := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.75, 0.75)
	assert_eq(other_contact.order_against(three_quarters), RealmCircleTime.Order.SAME)
	assert_eq(old_contact.order_against(other_contact), RealmCircleTime.Order.BEFORE)
	var initial_revision := geometry.revision

	# At the first quarter tick the two centers are 2 and 9.5. The preceding
	# impulse changes the receiving circle's remaining destination.
	var suffix := geometry.fork()
	assert_true(suffix.commit_circle_pose(&"moving", 0, RealmSweep.Point.new(9.5, 0)))
	assert_true(suffix.stage_circle_motion(&"moving", 0, RealmSweep.Point.new(11, 0)))
	var suffix_start := RealmSweep.Point.new(2, 0)
	var resampled := suffix.certify_circle_sweep(&"outer", suffix_start, finish, 2.0, BODY)
	assert_eq(resampled.contacts.size(), 1)
	assert_almost_eq(resampled.contacts[0].proof.earliest, 7.0 / 9.0, 1e-15)
	var replacement := resampled.contacts[0].proof.in_tick_interval(0.25, 1.0)
	assert_not_null(replacement)
	assert_almost_eq(replacement.earliest, 5.0 / 6.0, 1e-15)
	assert_eq(replacement.order_against(other_contact), RealmCircleTime.Order.AFTER)

	assert_true(suffix.stage_circle_motion(&"moving", 0, RealmSweep.Point.new(18.5, 0)))
	var separated := suffix.certify_circle_sweep(&"outer", suffix_start, finish, 2.0, BODY)
	assert_true(separated.contacts.is_empty() and separated.unresolved.is_empty())
	assert_eq(geometry.revision, initial_revision)
	assert_eq(geometry.circle_center(&"moving", 0).x, 10.0)


func test_certified_sweep_orders_far_walls_and_retains_the_tangent_contact() -> void:
	var geometry := RealmGeometry.new(&"outer")
	var far := 1_000_000_000_000.0
	var start := RealmSweep.Point.new(far, -far)
	var finish := RealmSweep.Point.new(far + 64.0, -far)
	for slot: int in [1, 0]:
		var wall := RealmOutline.Edge.new()
		var x := far + 16.0 + float(slot) / 1024.0
		wall.first = RealmSweep.Point.new(x, -far - 4.0)
		wall.last = RealmSweep.Point.new(x, -far + 4.0)
		assert_true(geometry.add_segment(&"wall", slot, wall, BLOCKER, true))
	assert_true(geometry.add_circle(&"tangent", 0, RealmSweep.Point.new(far + 32.0, -far + 0.125), 0.0, BODY))
	var result := geometry.certify_circle_sweep(&"outer", start, finish, 0.125, BODY | BLOCKER)
	assert_eq(result.contacts.size(), 3)
	assert_true(result.unresolved.is_empty())
	var walls: Dictionary[int, RealmGeometry.Contact] = {}
	for contact: RealmGeometry.Contact in result.contacts:
		if contact.entity == &"wall":
			walls[contact.shape] = contact
		else:
			assert_true(contact.proof.earliest <= 0.5 and contact.proof.latest >= 0.5)
	var first := walls[0]
	var second := walls[1]
	assert_eq(first.proof.order_against(second.proof), RealmCircleTime.Order.BEFORE)


func test_displacement_stops_at_thin_wall_and_commits_before_the_child_query() -> void:
	var geometry := RealmGeometry.new(&"outer")
	var far := 1_000_000_000_000.0
	var start := RealmSweep.Point.new(far, -far)
	var finish := RealmSweep.Point.new(far + 64.0, -far)
	assert_true(geometry.add_circle(&"mover", 0, start, 0.125, BODY))
	var edge := RealmOutline.Edge.new()
	edge.first = RealmSweep.Point.new(far + 16.0, -far - 4.0)
	edge.last = RealmSweep.Point.new(far + 16.0, -far + 4.0)
	assert_true(geometry.add_segment(&"door", 1, edge, BLOCKER, false))
	assert_true(geometry.add_segment(&"door", 0, edge, BLOCKER, false))
	var result := geometry.displace_circle(&"mover", 0, finish, BLOCKER)
	assert_not_null(result)
	if result == null:
		return
	assert_eq(result.revision, 4)
	assert_eq(result.stopped_by.size(), 2)
	assert_eq(result.stopped_by[0].shape, 0)
	assert_eq(result.stopped_by[1].shape, 1)
	assert_lt(result.finish.x, far + 15.875)
	assert_almost_eq(result.finish.x - far, 15.875, 0.001)
	assert_eq(geometry.circle_center(&"mover", 0).x, result.finish.x)
	assert_true(geometry.remove_mutable(&"door", 0))
	assert_true(geometry.remove_mutable(&"door", 1))
	var next := geometry.displace_circle(&"mover", 0, finish, BLOCKER)
	assert_eq(next.revision, 7)
	assert_eq(next.finish.x, finish.x)
	assert_true(next.stopped_by.is_empty())
	assert_eq(result.stopped_by.size(), 2)


func test_displacement_can_retreat_from_initial_overlap_and_stop_at_certified_tangent() -> void:
	var geometry := RealmGeometry.new(&"outer")
	var start := RealmSweep.Point.new(-0.5, 0.0)
	assert_true(geometry.add_circle(&"mover", 0, start, 1.0, BODY))
	var edge := RealmOutline.Edge.new()
	edge.first = RealmSweep.Point.new(0.0, -8.0)
	edge.last = RealmSweep.Point.new(0.0, 8.0)
	assert_true(geometry.add_segment(&"wall", 0, edge, BLOCKER, true))
	var into := geometry.displace_circle(&"mover", 0, RealmSweep.Point.new(0.5, 0.0), BLOCKER)
	assert_not_null(into)
	assert_eq(into.finish.x, start.x)
	assert_eq(into.revision, 2)
	assert_eq(into.stopped_by[0].proof.latest, 0.0)
	var retreat := geometry.displace_circle(&"mover", 0, RealmSweep.Point.new(-4.0, 0.0), BLOCKER)
	assert_not_null(retreat)
	assert_eq(retreat.finish.x, -4.0)
	assert_eq(retreat.revision, 3)
	assert_true(retreat.stopped_by.is_empty())
	var wide := RealmGeometry.new(&"outer")
	var scale := 65536.0
	assert_true(wide.add_circle(&"mover", 0, RealmSweep.Point.new(0.0, 0.0), 5.0 * scale, BODY))
	assert_true(wide.add_circle(&"tangent", 0, RealmSweep.Point.new(2.0 * scale, 11.0 * scale), 0.0, BLOCKER))
	var diagonal := RealmSweep.Point.new(12.0 * scale, 16.0 * scale)
	var proof := wide.certify_circle_sweep(&"outer", RealmSweep.Point.new(0.0, 0.0), diagonal, 5.0 * scale, BLOCKER)
	assert_true(proof.unresolved.is_empty())
	assert_eq(proof.contacts.size(), 1)
	var clipped := wide.displace_circle(&"mover", 0, diagonal, BLOCKER)
	assert_not_null(clipped)
	if clipped == null:
		return
	assert_eq(clipped.stopped_by[0].entity, &"tangent")
	assert_eq(wide.revision, 3)
	assert_gt(wide.circle_center(&"mover", 0).x, 0.0)
	assert_lt(wide.circle_center(&"mover", 0).x, diagonal.x * 0.5)
