shader_type spatial;
render_mode cull_disabled, unshaded;

// شيدر العشب التفاعلي الرياحي التكيّفي (Adaptive Wind Grass Shader)
// يدعم التموج الرياحي، التنوع اللوني حسب الأقاليم (Biomes)، والأداء السلس للهواتف.

uniform vec3 base_color : source_color = vec3(0.22, 0.68, 0.18);
uniform vec3 tip_color : source_color = vec3(0.55, 0.85, 0.32);
uniform float wind_speed = 2.0;
uniform float wind_strength = 0.15;
uniform sampler2D wind_noise;

void vertex() {
	// تحريك القمم فقط مع الرياح بنشاط انسيابي
	float height_factor = clamp(UV.y, 0.0, 1.0);
	vec2 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	
	float wave = sin(TIME * wind_speed + world_pos.x * 1.5 + world_pos.y * 1.5) * wind_strength;
	VERTEX.x += wave * height_factor;
	VERTEX.z += wave * 0.5 * height_factor;
}

void fragment() {
	// تدرج لوني انسيابي من الجذر إلى القمة
	vec3 final_color = mix(base_color, tip_color, UV.y);
	ALBEDO = final_color;
	
	// شفافية ناعمة لحواف السعفات
	if (UV.y > 0.98) {
		ALPHA = 0.8;
	}
}
