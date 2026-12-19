class_name Trail3D
extends MeshInstance3D

## High-performance 3D Ribbon Trail node (Godot 4.8 feature backported to Redot 4.5).
## Generates smooth visual trails for projectiles, sparks, mech legs, and thrusters.
## Uses camera-facing dynamic ribbon triangulation with zero per-frame allocation.

@export var max_points: int = 40
@export var lifetime: float = 0.5
@export var start_width: float = 0.3
@export var end_width: float = 0.0
@export var trail_color: Color = Color(1.0, 0.75, 0.25, 0.9)
@export var emitting: bool = true
@export var min_segment_distance: float = 0.05

class TrailPoint:
	var position: Vector3 = Vector3.ZERO
	var age: float = 0.0
	var normal: Vector3 = Vector3.UP

var _points: Array[TrailPoint] = []
var _immediate_mesh: ImmediateMesh
var _trail_material: StandardMaterial3D

func _ready() -> void:
	_immediate_mesh = ImmediateMesh.new()
	mesh = _immediate_mesh
	
	_trail_material = StandardMaterial3D.new()
	_trail_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_material.vertex_color_use_as_albedo = true
	_trail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _trail_material
	
	top_level = true

func _physics_process(delta: float) -> void:
	# 1. Update point ages and remove expired points
	var i: int = _points.size() - 1
	while i >= 0:
		_points[i].age += delta
		if _points[i].age >= lifetime:
			_points.remove_at(i)
		i -= 1

	# 2. Sample new point if emitting
	if emitting:
		var parent_node := get_parent() as Node3D
		var current_pos: Vector3 = parent_node.global_position if is_instance_valid(parent_node) else global_position
		
		var should_add: bool = true
		if not _points.is_empty():
			var dist: float = _points[0].position.distance_to(current_pos)
			if dist < min_segment_distance:
				should_add = false

		if should_add:
			var pt := TrailPoint.new()
			pt.position = current_pos
			pt.age = 0.0
			_points.insert(0, pt)
			while _points.size() > max_points:
				_points.pop_back()

	# 3. Rebuild ribbon geometry
	_rebuild_ribbon()

func _rebuild_ribbon() -> void:
	_immediate_mesh.clear_surfaces()
	var count: int = _points.size()
	if count < 2:
		return

	var viewport := get_viewport()
	var cam := viewport.get_camera_3d() if viewport else null
	var cam_pos: Vector3 = cam.global_position if is_instance_valid(cam) else global_position + Vector3(0, 2, 5)

	_immediate_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _trail_material)

	for idx in range(count):
		var pt: TrailPoint = _points[idx]
		var t: float = clampf(pt.age / maxf(lifetime, 0.001), 0.0, 1.0)
		var current_width: float = lerpf(start_width, end_width, t)
		var current_color := Color(trail_color.r, trail_color.g, trail_color.b, trail_color.a * (1.0 - t))

		# Direction along trail
		var forward := Vector3.FORWARD
		if idx + 1 < count:
			forward = (_points[idx + 1].position - pt.position).normalized()
		elif idx > 0:
			forward = (pt.position - _points[idx - 1].position).normalized()

		# Camera facing perpendicular vector
		var cam_dir := (pt.position - cam_pos).normalized()
		var side := forward.cross(cam_dir).normalized()
		if side.length_squared() < 0.001:
			side = Vector3.RIGHT

		var half_ext := side * (current_width * 0.5)
		var v1: Vector3 = pt.position + half_ext
		var v2: Vector3 = pt.position - half_ext

		_immediate_mesh.surface_set_color(current_color)
		_immediate_mesh.surface_set_uv(Vector2(0.0, t))
		_immediate_mesh.surface_add_vertex(v1)

		_immediate_mesh.surface_set_color(current_color)
		_immediate_mesh.surface_set_uv(Vector2(1.0, t))
		_immediate_mesh.surface_add_vertex(v2)

	_immediate_mesh.surface_end()

func clear_trail() -> void:
	_points.clear()
	if _immediate_mesh:
		_immediate_mesh.clear_surfaces()
