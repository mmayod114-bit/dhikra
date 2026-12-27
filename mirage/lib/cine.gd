class_name Cine
extends CanvasLayer
## طبقة السينما: توهّج، تباين، فصل لوني (ظل أزرق/ضوء دافئ)، حدّة، وتعتيم أطراف.

const CODE := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float hurt = 0.0;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec3 soft = (textureLod(screen, SCREEN_UV + vec2(px.x, 0.0), 0.0).rgb + textureLod(screen, SCREEN_UV - vec2(px.x, 0.0), 0.0).rgb
		+ textureLod(screen, SCREEN_UV + vec2(0.0, px.y), 0.0).rgb + textureLod(screen, SCREEN_UV - vec2(0.0, px.y), 0.0).rgb) * 0.25;
	c += (c - soft) * 0.35;
	c = min(c * 0.93, 0.74 + (c * 0.93 - 0.74) * 0.4);
	vec3 glow = textureLod(screen, SCREEN_UV, 3.0).rgb * 0.6 + textureLod(screen, SCREEN_UV, 5.0).rgb * 0.4;
	c += max(glow - 0.84, vec3(0.0)) * 0.45;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c *= mix(vec3(0.90, 0.98, 1.10), vec3(1.08, 1.01, 0.90), smoothstep(0.15, 0.75, l));
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.28);
	float d = distance(SCREEN_UV, vec2(0.5));
	c *= 1.0 - smoothstep(0.42, 0.85, d) * 0.42;
	c = mix(c, vec3(0.55, 0.02, 0.0), smoothstep(0.3, 0.75, d) * hurt);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
"""

var mat: ShaderMaterial

func _ready() -> void:
	layer = 0
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := Shader.new()
	s.code = CODE
	mat = ShaderMaterial.new()
	mat.shader = s
	r.material = mat
	add_child(r)

## يحمرّ الطرف عند ضعف الدرع
func health(hp: float) -> void:
	mat.set_shader_parameter("hurt", clampf((45.0 - hp) / 45.0, 0.0, 0.8))
