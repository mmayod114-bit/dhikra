class_name Scenery
## بحيرات (مواقع تُحفر في التضاريس)، ماء متموّج، وأعمدة إنارة تعمل ليلًا.

# [إزاحة عن مركز الحي، نصف القطر، العمق تحت منسوب الماء]
const LAKES := [[Vector2(-150, 95), 46.0, 3.5], [Vector2(215, -55), 38.0, 3.0], [Vector2(-55, -215), 55.0, 4.5]]

static func carve(x: float, z: float, h: float, c: Vector2) -> float:
	for l: Array in LAKES:
		var d := Vector2(x, z).distance_to(c + (l[0] as Vector2))
		var r: float = l[1]
		if d < r * 1.8:
			h = lerpf(h, BiomeWorld.WL - float(l[2]), smoothstep(r * 1.8, r * 0.55, d))
	var dz := z - (c.y + 115.0)
	if absf(dz) < 120.0:
		var off := absf(x - stream_x(dz, c))
		h -= 2.4 * smoothstep(9.0, 2.0, off) * smoothstep(120.0, 90.0, absf(dz))
	return h

static func stream_x(dz: float, c: Vector2) -> float:
	return c.x + 36.0 + sin(dz * 0.045) * 9.0 + sin(dz * 0.11) * 3.0

static func stream(host: Node3D, c: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev: Array = []
	for i in 73:
		var dz := -105.0 + i * 210.0 / 72.0
		var x := stream_x(dz, c)
		var z := c.y + 115.0 + dz
		var y := BiomeWorld.h_at(x, z) + 0.9
		var cur := [Vector3(x - 3.6, y, z), Vector3(x + 3.6, y, z)]
		if not prev.is_empty():
			for v: Vector3 in [prev[0], prev[1], cur[0], prev[1], cur[1], cur[0]]:
				st.add_vertex(v)
		prev = cur
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = water_material()
	host.add_child(mi)

static func water_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, specular_schlick_ggx;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 wave(vec2 p, vec2 d, float f, float s) { return d * f * cos(dot(p, d) * f + TIME * s); }
void fragment() {
	vec2 q = wp.xz + vec2(sin(wp.z * 0.23 + TIME * 0.4) + sin(wp.x * 0.11), cos(wp.x * 0.19 - TIME * 0.3) + cos(wp.z * 0.07)) * 1.7;
	float far = 1.0 - smoothstep(35.0, 160.0, length(VERTEX));
	vec2 g = (wave(q, vec2(0.8, 0.6), 0.9, 1.3) * 0.03 + wave(q, vec2(-0.5, 0.87), 1.7, 1.9) * 0.02 + wave(q, vec2(0.2, -0.98), 3.3, 2.7) * 0.012) * far;
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(vec3(0.015, 0.11, 0.13), vec3(0.25, 0.45, 0.52), fr);
	ROUGHNESS = 0.05;
	METALLIC = 0.15;
	ALPHA = mix(0.78, 0.96, fr);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

static func lamps(host: Node3D, center: Vector2, num := 8, radius := 17.0) -> int:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.09, 0.09, 0.1)
	metal.metallic = 0.8
	metal.roughness = 0.4
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(1.0, 0.82, 0.5)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.72, 0.35)
	glass.emission_energy_multiplier = 2.5
	for i in num:
		var p := center + Vector2.from_angle(TAU * i / num) * radius
		var at := Vector3(p.x, BiomeWorld.h_at(p.x, p.y), p.y)
		for part: Array in [[Vector3(0.14, 3.4, 0.14), 1.7, metal], [Vector3(0.34, 0.42, 0.34), 3.55, glass], [Vector3(0.5, 0.08, 0.5), 3.82, metal], [Vector3(0.4, 0.3, 0.4), 0.15, metal]]:
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = part[0]
			mi.mesh = b
			mi.material_override = part[2]
			mi.position = at + Vector3(0, part[1], 0)
			mi.visibility_range_end = 400.0
			host.add_child(mi)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.74, 0.42)
		l.light_energy = 2.2
		l.omni_range = 13.0
		l.position = at + Vector3(0, 3.4, 0)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 70.0
		l.add_to_group("night_lights")
		host.add_child(l)
	return num
