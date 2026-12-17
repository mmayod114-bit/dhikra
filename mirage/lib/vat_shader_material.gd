class_name VATShaderMaterial
extends ShaderMaterial

## Vertex Animation Texture (VAT) Shader for Redot 4.5.
## Allows Unreal-grade complex simulations (Alembic/Chaos) to run on Mobile
## by reading vertex positions from a texture instead of CPU bone skinning.

func _init() -> void:
	shader = Shader.new()
	shader.code = """
shader_type spatial;

uniform sampler2D position_texture;
uniform sampler2D normal_texture;
uniform float anim_speed = 1.0;
uniform float anim_offset = 0.0;
uniform int frame_count = 60;

void vertex() {
	float time = mod(TIME * anim_speed + anim_offset, 1.0);
	float frame = floor(time * float(frame_count));
	vec2 uv = vec2(UV.x, frame / float(frame_count));
	
	vec3 pos_offset = texture(position_texture, uv).rgb;
	vec3 norm_offset = texture(normal_texture, uv).rgb;
	
	VERTEX += pos_offset;
	NORMAL = normalize(NORMAL + norm_offset);
}

void fragment() {
	ALBEDO = vec3(0.6, 0.5, 0.4);
	ROUGHNESS = 0.8;
}
"""
