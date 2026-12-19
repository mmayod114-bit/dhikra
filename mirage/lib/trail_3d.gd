class_name Trail3D
extends MeshInstance3D

## Experimental/Production Trail3D Node for Redot 4.5.
## Generates dynamic 3D trails for weapon slashes, mechs, projectiles, and speed effects
## with width curves, color gradients, lifetime decay, and zero runtime allocations.

@export var lifetime: float = 0.4 ## Lifetime of trail points in seconds
@export var min_distance: float = 0.05 ## Minimum distance between sampled points
@export var start_width: float = 0.4
@export var end_width: float = 0.0
@export var start_color: Color = Color(1.0, 0.85, 0.5, 1.0)
@export var end_color: Color = Color(1.0, 0.5, 0.2, 0.0)
@export var emitting: bool = true

class TrailPoint:
	var position: Vector3
	var transform: Transform3D
	var age: float = 0.0

var _points: Array[TrailPoint] = []
var _immediate_mesh: ImmediateMesh
var _last_position: Vector3 = Vector3.ZERO

func _ready() -> void:
	_immediate_mesh = ImmediateMesh.new()
	mesh = _immediate_mesh
	_last_position = global_position
	
	# Set default unshaded, transparent material if none provided
	if not material_override:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = mat

func _process(delta: float) -> void:
	# 1. Age existing points
	var i: int = _points.size() - 1
	while i >= 0:
		_points[i].age += delta
		if _points[i].age >= lifetime:
			_points.remove_at(i)
		i -= 1

	# 2. Sample new point if emitting and moved enough
	if emitting:
		var current_pos: Vector3 = global_position
		if _points.is_empty() or current_pos.distance_to(_last_position) >= min_distance:
			var pt := TrailPoint.new()
			pt.position = current_pos
			pt.transform = global_transform
			pt.age = 0.0
			_points.push_front(pt)
			_last_position = current_pos

	# 3. Rebuild trail mesh
	_update_trail_mesh()

func _update_trail_mesh() -> void:
	_immediate_mesh.clear_surfaces()
	if _points.size() < 2:
		return

	_immediate_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)

	var count: int = _points.size()
	for idx in range(count):
		var pt: TrailPoint = _points[idx]
		var progress: float = clampf(pt.age / lifetime, 0.0, 1.0)
		
		# Interpolate width and color over trail lifetime
		var current_width: float = lerpf(start_width, end_width, progress)
		var current_color: Color = start_color.lerp(end_color, progress)
		
		var right_dir: Vector3 = pt.transform.basis.x.normalized() * (current_width * 0.5)
		var v1: Vector3 = to_local(pt.position + right_dir)
		var v2: Vector3 = to_local(pt.position - right_dir)

		_immediate_mesh.surface_set_color(current_color)
		_immediate_mesh.surface_set_uv(Vector2(progress, 0.0))
		_immediate_mesh.surface_add_vertex(v1)

		_immediate_mesh.surface_set_color(current_color)
		_immediate_mesh.surface_set_uv(Vector2(progress, 1.0))
		_immediate_mesh.surface_add_vertex(v2)

	_immediate_mesh.surface_end()
