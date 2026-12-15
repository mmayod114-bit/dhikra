class_name CameraArm
extends RefCounted

static var _cached_shape: SphereShape3D = null

static func _get_shape(radius: float) -> SphereShape3D:
	if not _cached_shape:
		_cached_shape = SphereShape3D.new()
	_cached_shape.radius = radius
	return _cached_shape

static func resolve(space: PhysicsDirectSpaceState3D, head: Vector3, dir: Vector3, dist: float, mask: int, radius: float = 0.22) -> float:
	if not space:
		return dist
		
	var shape := _get_shape(radius)
	var parameters := PhysicsShapeQueryParameters3D.new()
	parameters.shape = shape
	parameters.transform = Transform3D(Basis(), head)
	parameters.motion = dir * dist
	parameters.collision_mask = mask
	parameters.margin = 0.01
	
	var result := space.cast_motion(parameters)
	if result.size() >= 2:
		var safe_fraction: float = result[0]
		return maxf(0.1, dist * safe_fraction)
		
	return dist
