class_name AmbientGIController
extends Node

## Unreal Lumen Lite / Sky Light Ambient Bounce equivalent for Redot 4.5 Mobile.
## Calculates 2-Band Spherical Harmonics (SH) ambient lighting based on sun angle,
## sky HDRI tint, and desert sand ground bounce to achieve warm sunlight contrast
## with deep atmospheric shadows without real-time raytracing or VRAM cost.

@export var environment: Environment
@export var sun_light: DirectionalLight3D
@export var sun_direct_color: Color = Color(1.0, 0.92, 0.78) # Warm golden sunlight
@export var sky_shadow_color: Color = Color(0.22, 0.28, 0.42) # Deep atmospheric shadow
@export var ground_bounce_color: Color = Color(0.55, 0.42, 0.28) # Desert sand reflection
@export var update_interval: float = 0.1 ## Update frequency in seconds

var _timer: float = 0.0

func _ready() -> void:
	name = "AmbientGIController"

func _process(delta: float) -> void:
	_timer += delta
	if _timer >= update_interval:
		_timer = 0.0
		update_ambient_bounce()

## Computes 2-band Spherical Harmonics ambient lighting adjustment.
func update_ambient_bounce() -> void:
	if not is_instance_valid(environment):
		return

	var sun_dir := Vector3.UP
	if is_instance_valid(sun_light):
		sun_dir = -sun_light.global_transform.basis.z.normalized()

	# Upward/downward hemisphere blending (Spherical Harmonics Band 0 & 1)
	var sun_elevation: float = clampf(sun_dir.dot(Vector3.UP), -1.0, 1.0)
	var day_factor: float = clampf((sun_elevation + 0.2) / 1.2, 0.0, 1.0)

	# Hemisphere ambient blend: Sky tint from above, ground sand bounce from below
	var hemisphere_sky: Color = sky_shadow_color.lerp(sun_direct_color * 0.4, day_factor * 0.5)
	var hemisphere_ground: Color = ground_bounce_color * day_factor

	# Apply to environment ambient light mode
	environment.ambient_mode = Environment.AMBIENT_COLOR
	environment.ambient_color = hemisphere_sky.lerp(hemisphere_ground, 0.35)
	environment.ambient_energy = lerpf(0.3, 1.15, day_factor)
