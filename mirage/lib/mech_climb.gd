class_name MechClimb
extends RefCounted

static func ledge_free(space: PhysicsDirectSpaceState3D, pos: Vector3, face: Vector3, mask: int) -> Dictionary:
	var result_dict := {"ok": false, "target": Vector3.ZERO}
	if not space:
		return result_dict
		
	var ray_start := pos + Vector3(0, 1.8, 0) + (face * 0.3)
	var ray_end := ray_start + Vector3(0, -2.2, 0)
	
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end, mask)
	var ray_result := space.intersect_ray(query)
	
	if ray_result.is_empty():
		return result_dict
		
	var hit_pos: Vector3 = ray_result.position
	var candidate_pos := hit_pos + (face * 0.4) + Vector3(0, 0.1, 0)
	
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.5
	
	var shape_params := PhysicsShapeQueryParameters3D.new()
	shape_params.shape = capsule
	shape_params.transform = Transform3D(Basis(), candidate_pos + Vector3(0, 0.75, 0))
	shape_params.collision_mask = mask
	shape_params.margin = 0.04
	
	var collisions := space.intersect_shape(shape_params, 1)
	if collisions.is_empty():
		result_dict["ok"] = true
		result_dict["target"] = candidate_pos
		
	return result_dict

static func align_basis(cur: Basis, wall_normal: Vector3, dt: float) -> Basis:
	var target_forward := (-wall_normal).normalized()
	target_forward.y = 0.0
	if target_forward.length_squared() < 0.001:
		return cur
	target_forward = target_forward.normalized()
	
	var up := Vector3.UP
	var right := up.cross(target_forward).normalized()
	var corrected_up := target_forward.cross(right).normalized()
	
	var target_basis := Basis(right, corrected_up, target_forward)
	return cur.slerp(target_basis, clampf(dt * 12.0, 0.0, 1.0))
