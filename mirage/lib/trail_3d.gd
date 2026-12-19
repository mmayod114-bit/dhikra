class_name Trail3D
extends MeshInstance3D

# نظام الأشرطة الضوئية والمسارات ثلاثية الأبعاد (Trail3D)
# مخصص لآثار أقدام الآلات والمقذوفات وحركة الخطّاف مع أداء خفيف للهاتف.

@export var target: Node3D
@export var max_points: int = 30
@export var width: float = 0.3
@export var lifetime: float = 0.5

var points: Array[Vector3] = []
var times: Array[float] = []
var immediate_mesh: ImmediateMesh

func _ready() -> void:
	immediate_mesh = ImmediateMesh.new()
	mesh = immediate_mesh

func _process(delta: float) -> void:
	if target != null:
		var current_pos := target.global_position
		if points.is_empty() or points.back().distance_to(current_pos) > 0.1:
			points.append(current_pos)
			times.append(lifetime)
			if points.size() > max_points:
				points.pop_front()
				times.pop_front()

	# تحديث أزمنة تلاشي النقاط
	for i in range(times.size() - 1, -1, -1):
		times[i] -= delta
		if times[i] <= 0.0:
			times.remove_at(i)
			points.remove_at(i)

	_draw_trail()

func _draw_trail() -> void:
	immediate_mesh.clear_surfaces()
	if points.size() < 2:
		return

	immediate_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(points.size()):
		var alpha := times[i] / lifetime
		var pt := points[i]
		var side := Vector3.UP.cross(Vector3.FORWARD) * (width * 0.5 * alpha)
		
		immediate_mesh.surface_set_uv(Vector2(float(i) / points.size(), 0.0))
		immediate_mesh.surface_add_vertex(pt - side)
		
		immediate_mesh.surface_set_uv(Vector2(float(i) / points.size(), 1.0))
		immediate_mesh.surface_add_vertex(pt + side)
		
	immediate_mesh.surface_end()
