class_name WaterSurface
extends MeshInstance3D

@export_range(10.0, 500.0, 1.0) var water_size: float = 100.0:
	set(value):
		water_size = value
		_update_mesh_and_material()

@export_range(8, 96, 2) var subdivisions: int = 48:
	set(value):
		subdivisions = clampi(value, 8, 96)
		_update_mesh_and_material()

@export var water_color: Color = Color(0.12, 0.35, 0.45, 1.0):
	set(value):
		water_color = value
		_update_material_params()

@export var foam_color: Color = Color(0.85, 0.90, 0.92, 1.0):
	set(value):
		foam_color = value
		_update_material_params()

@export var wave_directions: Array[Vector2] = [
	Vector2(1.0, 0.0),
	Vector2(0.7, 0.7),
	Vector2(-0.4, 0.9)
]:
	set(value):
		wave_directions = value
		_normalize_wave_directions()
		_update_material_params()

@export var wave_amplitudes: Array[float] = [0.6, 0.3, 0.15]:
	set(value):
		wave_amplitudes = value
		_update_material_params()

@export var wave_lengths: Array[float] = [12.0, 6.0, 3.0]:
	set(value):
		wave_lengths = value
		_update_material_params()

@export var wave_speeds: Array[float] = [2.0, 3.5, 5.0]:
	set(value):
		wave_speeds = value
		_update_material_params()

var _time_elapsed: float = 0.0
var _shader_material: ShaderMaterial

func _ready() -> void:
	_normalize_wave_directions()
	_setup_mesh()
	_setup_shader()

func _process(delta: float) -> void:
	_time_elapsed += delta
	if _shader_material:
		_shader_material.set_shader_parameter("time", _time_elapsed)

func get_height(world_xz: Vector2, t: float) -> float:
	var total_height: float = 0.0
	for i in range(3):
		var dir: Vector2 = wave_directions[i] if i < wave_directions.size() else Vector2.RIGHT
		var amp: float = wave_amplitudes[i] if i < wave_amplitudes.size() else 0.1
		var length: float = wave_lengths[i] if i < wave_lengths.size() else 10.0
		var speed: float = wave_speeds[i] if i < wave_speeds.size() else 1.0
		
		var k: float = 2.0 * 3.14159265359 / maxf(length, 0.001)
		var w: float = speed * k
		var f: float = k * (dir.dot(world_xz)) + w * t
		total_height += amp * sin(f)
	return global_position.y + total_height

func _normalize_wave_directions() -> void:
	for i in range(wave_directions.size()):
		wave_directions[i] = wave_directions[i].normalized()

func _setup_mesh() -> void:
	var plane_mesh := PlaneMesh.new()
	plane_mesh.size = Vector2(water_size, water_size)
	plane_mesh.subdivide_width = subdivisions
	plane_mesh.subdivide_depth = subdivisions
	mesh = plane_mesh

func _setup_shader() -> void:
	_shader_material = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 water_alis_color : source_color = vec4(0.12, 0.35, 0.45, 1.0);
uniform vec4 foam_color : source_color = vec4(0.85, 0.90, 0.92, 1.0);
uniform float time = 0.0;

uniform vec2 dir1 = vec2(1.0, 0.0);
uniform float amp1 = 0.6;
uniform float len1 = 12.0;
uniform float spd1 = 2.0;

uniform vec2 dir2 = vec2(0.7, 0.7);
uniform float amp2 = 0.3;
uniform float len2 = 6.0;
uniform float spd2 = 3.5;

uniform vec2 dir3 = vec2(-0.4, 0.9);
uniform float amp3 = 0.15;
uniform float len3 = 3.0;
uniform float spd3 = 5.0;

vec3 gerstner_wave(vec2 dir, float amp, float wavelength, float speed, vec3 vertex_pos, inout vec3 tangent, inout vec3 binormal) {
	float k = 2.0 * 3.14159265359 / max(wavelength, 0.001);
	float c = speed;
	float f = k * (dir.x * vertex_pos.x + dir.y * vertex_pos.z) + c * time;
	float qa = amp * k;
	
	tangent += vec3(
		-dir.x * dir.x * qa * sin(f),
		dir.x * amp * k * cos(f),
		-dir.x * dir.y * qa * sin(f)
	);
	
	binormal += vec3(
		-dir.x * dir.y * qa * sin(f),
		dir.y * amp * k * cos(f),
		-dir.y * dir.y * qa * sin(f)
	);
	
	return vec3(
		dir.x * amp * cos(f),
		amp * sin(f),
		dir.y * amp * cos(f)
	);
}

void vertex() {
	vec3 vertex_pos = VERTEX;
	vec3 tangent = vec3(1.0, 0.0, 0.0);
	vec3 binormal = vec3(0.0, 0.0, 1.0);
	
	vec3 offset = vec3(0.0);
	offset += gerstner_wave(dir1, amp1, len1, spd1, vertex_pos, tangent, binormal);
	offset += gerstner_wave(dir2, amp2, len2, spd2, vertex_pos, tangent, binormal);
	offset += gerstner_wave(dir3, amp3, len3, spd3, vertex_pos, tangent, binormal);
	
	VERTEX = vertex_pos + offset;
	NORMAL = normalize(cross(binormal, tangent));
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float height_factor = clamp((VERTEX.y * 0.5) + 0.5, 0.0, 1.0);
	
	vec3 final_color = mix(water_alis_color.rgb, foam_color.rgb, smoothstep(0.55, 0.8, height_factor));
	ALBEDO = final_color + (vec3(0.1) * fresnel);
	ROUGHNESS = 0.15;
	SPECULAR = 0.5;
}
"""
	_shader_material.shader = shader
	material_override = _shader_material
	_update_material_params()

func _update_mesh_and_material() -> void:
	if is_inside_tree():
		_setup_mesh()

func _update_material_params() -> void:
	if not _shader_material:
		return
	_shader_material.set_shader_parameter("water_alis_color", water_color)
	_shader_material.set_shader_parameter("foam_color", foam_color)
	
	if wave_directions.size() >= 3:
		_shader_material.set_shader_parameter("dir1", wave_directions[0])
		_shader_material.set_shader_parameter("dir2", wave_directions[1])
		_shader_material.set_shader_parameter("dir3", wave_directions[2])
	if wave_amplitudes.size() >= 3:
		_shader_material.set_shader_parameter("amp1", wave_amplitudes[0])
		_shader_material.set_shader_parameter("amp2", wave_amplitudes[1])
		_shader_material.set_shader_parameter("amp3", wave_amplitudes[2])
	if wave_lengths.size() >= 3:
		_shader_material.set_shader_parameter("len1", wave_lengths[0])
		_shader_material.set_shader_parameter("len2", wave_lengths[1])
		_shader_material.set_shader_parameter("len3", wave_lengths[2])
	if wave_speeds.size() >= 3:
		_shader_material.set_shader_parameter("spd1", wave_speeds[0])
		_shader_material.set_shader_parameter("spd2", wave_speeds[1])
		_shader_material.set_shader_parameter("spd3", wave_speeds[2])
