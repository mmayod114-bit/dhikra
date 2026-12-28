class_name Wind
extends RefCounted
## تمايل النبات على كرت الشاشة (بلا أي حساب في المعالج).

const CODE := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 0.06;
uniform float height = 3.0;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = clamp(VERTEX.y / height, 0.0, 1.0);
	float g = sin(TIME * 1.3 + o.x * 0.11 + o.z * 0.07);
	float f = sin(TIME * 3.7 + o.x + VERTEX.x * 2.1 + VERTEX.z * 1.7) * 0.25;
	VERTEX.xz += vec2(0.8, 0.45) * (g + f) * strength * h * h * height;
}
void fragment() {
	vec4 c = texture(tex, UV) * tint;
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.85;
}"""

static var _shader: Shader

static func apply(mesh: Mesh, strength: float) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as BaseMaterial3D
		if m == null or m.albedo_texture == null:
			continue # بلا خامة: يبقى كما هو
		var s := ShaderMaterial.new()
		s.shader = _shader
		s.set_shader_parameter("tex", m.albedo_texture)
		s.set_shader_parameter("tint", m.albedo_color)
		s.set_shader_parameter("strength", strength)
		s.set_shader_parameter("height", maxf(mesh.get_aabb().end.y, 0.1))
		mesh.surface_set_material(i, s)
