class_name MapShot
extends RefCounted
## لقطة حقيقية للعالم من الأعلى تُصبغ كخريطة ورقية؛ تتبع أي توسعة تلقائيًا.

const SIZE := 2048

const CODE := """shader_type canvas_item;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + 1.0), f.x), f.y);
}
float lum(sampler2D t, vec2 uv) { return dot(texture(t, uv).rgb, vec3(0.3, 0.59, 0.11)); }
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * 1.4;
	vec3 c = texture(TEXTURE, UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float gx = lum(TEXTURE, UV + vec2(px.x, 0)) - lum(TEXTURE, UV - vec2(px.x, 0));
	float gy = lum(TEXTURE, UV + vec2(0, px.y)) - lum(TEXTURE, UV - vec2(0, px.y));
	float edge = smoothstep(0.04, 0.2, length(vec2(gx, gy)));
	vec3 paper = mix(vec3(0.46, 0.34, 0.21), vec3(0.90, 0.80, 0.58), smoothstep(0.05, 0.85, l));
	paper = mix(paper, vec3(0.45, 0.47, 0.27), smoothstep(0.0, 0.06, c.g - max(c.r, c.b)));
	paper = mix(paper, vec3(0.20, 0.44, 0.46), smoothstep(0.02, 0.1, c.b - c.r));
	paper *= 0.9 + 0.13 * noise(UV * 34.0) + 0.07 * noise(UV * 210.0);
	paper = mix(paper, vec3(0.20, 0.11, 0.05), edge * 0.8);
	float rim = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	paper *= mix(0.45, 1.0, smoothstep(0.0, 0.09, rim));
	COLOR = vec4(paper, 1.0);
}"""

static func material() -> ShaderMaterial:
	var s := Shader.new()
	s.code = CODE
	var m := ShaderMaterial.new()
	m.shader = s
	return m

static func take(host: Node, centre: Vector2, half: float) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.world_3d = host.get_viewport().world_3d
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = half * 2.0
	cam.far = 1600.0
	cam.position = Vector3(centre.x, 700.0, centre.y)
	cam.rotation.x = -PI / 2.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.5, 0.35)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.7)
	cam.environment = env
	vp.add_child(cam)
	host.add_child(vp)
	cam.current = true
	# مدى الرؤية يُلغى أثناء اللقطة وحدها وإلا اختفت المباني البعيدة عن الكاميرا
	var ranged := {}
	for g: GeometryInstance3D in host.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if g.visibility_range_end > 0.0:
			ranged[g] = g.visibility_range_end
			g.visibility_range_end = 0.0
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	for g in ranged:
		if is_instance_valid(g):
			g.visibility_range_end = ranged[g]
	vp.queue_free()
	return ImageTexture.create_from_image(img)
