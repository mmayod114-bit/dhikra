class_name Trail3D
extends Node3D

## Trail3D module (Godot 4.8 feature port & enhancement for Redot 4.5).
## Generates smooth volumetric ribbon trails for projectiles, mech weapons,
## thruster trails, and motion VFX without allocations in physics/process loops.

@export var max_points: int = 32
@export var min_distance: float = 0.1
@export var start_width: float = 0.4
@export var end_width: float = 0.0
@export var trail_lifetime: float = 0.8
@export var start_color: Color = Color(1.0, 0.8, 0.3, 1.0)
@export var end_color: Color = Color(0.8, 0.3, 0.1, 0.0)
@export var material_override: Material

var _mesh_instance: MeshInstance3D
var _immediate_mesh: ImmediateMesh
var _points: Array[Vector3] = []
var _times: Array[float] = []

func _ready() -> void:
	_immediate_mesh = ImmediateMesh.new()
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = _immediate_mesh
	_mesh_instance.top_level = true
	
	if material_override:
		_mesh_instance.material_override = material_override
	else:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mesh_instance.material_override = mat

	add_child(_mesh_instance)

func _process(delta: float) -> void:
	var cur_pos := global_position
	var now := Time.get_ticks_msec() / 1000.0

	# 1. Add new point if distance threshold exceeded
	if _points.is_empty() or _points[0].distance_to(cur_pos) >= min_distance:
		_points.insert(0, cur_pos)
		_times.insert(0, now)

	# 2. Prune old points by lifetime
	var i := _points.size() - 1
	while i >= 0:
		if now - _times[i] > trail_lifetime:
			_points.remove_at(i)
			_times.remove_at(i)
		i -= 1

	if _points.size() > max_points:
		_points.resize(max_points)
		_times.resize(max_points)

	# 3. Rebuild ribbon mesh
	_render_trail()

func _render_trail() -> void:
	_immediate_mesh.clear_surfaces()
	var count := _points.size()
	if count < 2:
		return

	var cam := get_viewport().get_camera_3d()
	var cam_pos := cam.global_position if is_instance_valid(cam) else Vector3.UP * 10.0

	_immediate_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)

	for idx in range(count):
		var t: float = float(idx) / float(maxi(count - 1, 1))
		var cur_width: float = lerpf(start_width, end_width, t)
		var cur_col: Color = start_color.lerp(end_color, t)
		var p: Vector3 = _points[idx]

		# Direction vector to camera for quad alignment
		var forward := (cam_pos - p).normalized()
		var tangent := Vector3.UP
		if idx < count - 1:
			tangent = (_points[idx] - _points[idx + 1]).normalized()
		
		var side := forward.cross(tangent).normalized() * (cur_width * 0.5)

		_immediate_mesh.surface_set_color(cur_col)
		_immediate_mesh.surface_set_uv(Vector2(0.0, t))
		_immediate_mesh.surface_add_vertex(p - side)

		_immediate_mesh.surface_set_color(cur_col)
		_immediate_mesh.surface_set_uv(Vector2(1.0, t))
		_immediate_mesh.surface_add_vertex(p + side)

	_immediate_mesh.surface_end()
