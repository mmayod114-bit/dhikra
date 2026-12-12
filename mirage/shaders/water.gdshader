shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_schlick_ggx;
// ماء واقعي خفيف للجوال: تموّجات إجرائية، فريزنل، رغوة عند الحافة، بريق الشمس
uniform vec4 deep_color : source_color = vec4(0.03, 0.22, 0.28, 0.92);
uniform vec4 shallow_color : source_color = vec4(0.18, 0.55, 0.58, 0.75);
uniform vec4 foam_color : source_color = vec4(0.92, 0.97, 0.98, 1.0);
uniform float speed = 0.35;
uniform float ripple_scale = 9.0;
uniform float edge_foam = 0.12;

float ripple(vec2 p, float t) {
	float a = sin(p.x * 1.7 + t * 1.3) * cos(p.y * 1.3 - t * 0.9);
	float b = sin((p.x + p.y) * 2.3 - t * 1.7) * 0.5;
	float c = sin(length(p) * 3.1 - t * 2.1) * 0.6;
	return (a + b + c) / 2.1;
}
void fragment() {
	vec2 uv = UV - 0.5;
	float r = length(uv) * 2.0;
	float t = TIME * speed;
	vec2 p = uv * ripple_scale;
	float e = 0.02;
	float h = ripple(p, t);
	float hx = ripple(p + vec2(e, 0.0), t);
	float hy = ripple(p + vec2(0.0, e), t);
	vec3 n = normalize(vec3((h - hx) / e * 0.06, 1.0, (h - hy) / e * 0.06));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	float depth_mix = smoothstep(0.0, 1.0, r);
	vec4 col = mix(deep_color, shallow_color, depth_mix);
	float foam = smoothstep(1.0 - edge_foam, 1.0, r) * (0.6 + 0.4 * h);
	foam += smoothstep(0.82, 0.98, h) * 0.25;
	ALBEDO = mix(col.rgb, foam_color.rgb, clamp(foam, 0.0, 1.0)) + fres * vec3(0.25, 0.35, 0.4);
	ALPHA = clamp(mix(col.a, 1.0, clamp(foam, 0.0, 1.0)) + fres * 0.2, 0.0, 1.0);
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	METALLIC = 0.0;
}
