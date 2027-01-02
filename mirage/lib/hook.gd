extends RefCounted
class_name Hook
## يختار نقطة تعلّق: أي سطح أمام الكاميرا، ثم الأشجار (بلا تصادم)، ثم مراسي الخريطة.

const REACH := 46.0

static func aim(world: Node3D, pl: CharacterBody3D, cam: Camera3D, anchors: Array) -> Array:
	var space := world.get_world_3d().direct_space_state
	var from := cam.global_position
	var fwd := -cam.global_basis.z
	var me := pl.global_position + Vector3(0, 0.6, 0)
	for pitch: float in [0.0, 0.2, 0.4, 0.62, -0.15]:
		for yaw: float in [0.0, 0.2, -0.2]:
			var dir := fwd.rotated(cam.global_basis.x.normalized(), pitch).rotated(Vector3.UP, yaw)
			var q := PhysicsRayQueryParameters3D.create(from, from + dir * (REACH + 8.0), 1, [pl.get_rid()])
			var h := space.intersect_ray(q)
			if h.is_empty():
				continue
			var p: Vector3 = h.position
			var d := me.distance_to(p)
			if d < 3.0 or d > REACH or ((h.normal as Vector3).y > 0.8 and p.y < me.y + 1.0):
				continue # الأرض المستوية ليست تعلقًا
			return [p, h.normal]
	var best := Vector3.INF
	var score := 0.8
	for mi: MultiMeshInstance3D in world.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := mi.multimesh
		if mm == null or mm.mesh == null or mm.mesh.get_aabb().size.y < 2.5 or mi.global_position.distance_to(me) > 140.0:
			continue
		var box := mm.mesh.get_aabb()
		var top := box.position + Vector3(box.size.x * 0.5, box.size.y * 0.75, box.size.z * 0.5)
		for i in mm.instance_count:
			var p: Vector3 = mi.global_transform * (mm.get_instance_transform(i) * top)
			var to := p - me
			var d := to.length()
			if d > 3.0 and d < REACH and fwd.dot(to / d) > score:
				score = fwd.dot(to / d)
				best = p
	for a: Vector3 in anchors:
		var to := a - me
		var d := to.length()
		if d > 2.0 and d < REACH and fwd.dot(to / d) > score:
			score = fwd.dot(to / d)
			best = a
	return [] if best == Vector3.INF else [best, Vector3.UP]
