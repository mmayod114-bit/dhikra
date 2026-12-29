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

## ماء بعمق حقيقي: امتصاص اللون مع العمق، انكسار القاع، رغوة الشاطئ، تموجات خرائط عادية، بريق الشمس
static var _water_mat: ShaderMaterial

static func water_material() -> ShaderMaterial:
	if _water_mat != null:
		return _water_mat
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, specular_schlick_ggx, depth_draw_opaque;
uniform sampler2D n1 : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = wp.xz;
	float far = 1.0 - smoothstep(40.0, 220.0, length(VERTEX));
	vec3 a = texture(n1, q * 0.085 + TIME * vec2(0.022, 0.013)).rgb * 2.0 - 1.0;
	vec3 b = texture(n1, q.yx * 0.23 - TIME * vec2(0.031, -0.019)).rgb * 2.0 - 1.0;
	vec3 c = texture(n1, q * 0.017 + TIME * vec2(-0.006, 0.008)).rgb * 2.0 - 1.0;
	vec2 g = (a.xy * 0.35 + b.xy * 0.22 + c.xy * 0.45) * mix(0.25, 1.0, far);
	vec3 n = normalize(vec3(g.x, 1.0, g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float raw = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, raw) * 2.0 - 1.0, 1.0);
	float depth = max(0.0, VERTEX.z - v.z / v.w); // سمك الماء على خط النظر
	vec2 off = g * 0.035 * clamp(depth, 0.0, 1.0);
	vec3 bed = textureLod(screen_tex, SCREEN_UV + off, 0.0).rgb;
	vec3 through = bed * exp(-depth * vec3(0.75, 0.28, 0.2));
	vec3 body = mix(vec3(0.05, 0.3, 0.28), vec3(0.008, 0.07, 0.11), smoothstep(0.5, 5.0, depth));
	vec3 water = mix(through, body, 1.0 - exp(-depth * 0.55));

	float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	vec3 r = reflect(-(INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, n);
	vec3 sky = mix(vec3(0.78, 0.72, 0.6), vec3(0.3, 0.5, 0.78), clamp(r.y * 2.0, 0.0, 1.0));

	float fn = texture(foam_tex, q * 0.19 + TIME * vec2(0.02, -0.015)).r * texture(foam_tex, q * 0.31 - TIME * 0.018).r;
	float bands = smoothstep(0.55, 0.9, sin(depth * 14.0 - TIME * 2.2) * 0.5 + 0.5) * (1.0 - smoothstep(0.1, 0.9, depth));
	float foam = clamp((1.0 - smoothstep(0.0, 0.28, depth)) + bands, 0.0, 1.0) * smoothstep(0.1, 0.38, fn + 0.08);

	ALBEDO = mix(vec3(0.0), vec3(0.9, 0.93, 0.9), foam);
	EMISSION = mix(water, sky, fr) * (1.0 - foam);
	ROUGHNESS = mix(0.06, 0.9, foam);
	SPECULAR = 0.8;
	ALPHA = smoothstep(0.0, 0.06, depth);
}
"""
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var waves := NoiseTexture2D.new()
	waves.seamless = true
	waves.as_normal_map = true
	waves.bump_strength = 6.0
	waves.generate_mipmaps = true
	waves.noise = noise
	var cells := FastNoiseLite.new()
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.frequency = 0.06
	var foam := NoiseTexture2D.new()
	foam.seamless = true
	foam.noise = cells
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = sh
	_water_mat.set_shader_parameter("n1", waves)
	_water_mat.set_shader_parameter("foam_tex", foam)
	return _water_mat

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
