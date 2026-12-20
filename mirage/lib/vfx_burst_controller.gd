class_name VFXBurstController
extends Node

## Advanced VFX Burst Controller (Effekseer alternative for Redot 4.5).
## Manages complex multi-layered particle effects (explosions, combat impacts,
## mechanical sparks) using the native GPUParticles3D system with pooled execution.

@export var primary_particles: GPUParticles3D
@export var secondary_debris: GPUParticles3D
@export var impact_light: OmniLight3D
@export var impact_sound: AudioStreamPlayer3D

func _ready() -> void:
	name = "VFXBurstController"
	if is_instance_valid(impact_light):
		impact_light.visible = false

func trigger_vfx(pos: Vector3, normal: Vector3 = Vector3.UP) -> void:
	global_position = pos
	if normal.length_squared() > 0.001:
		look_at(pos + normal, Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT)

	if is_instance_valid(primary_particles):
		primary_particles.restart()
		primary_particles.emitting = true
	
	if is_instance_valid(secondary_debris):
		secondary_debris.restart()
		secondary_debris.emitting = true

	if is_instance_valid(impact_light):
		impact_light.visible = true
		var t := create_tween()
		t.tween_property(impact_light, "light_energy", 2.5, 0.05)
		t.tween_property(impact_light, "light_energy", 0.0, 0.25)
		t.chain().tween_callback(func(): impact_light.visible = false)

	if is_instance_valid(impact_sound) and impact_sound.stream:
		impact_sound.pitch_scale = randf_range(0.9, 1.1)
		impact_sound.play()
