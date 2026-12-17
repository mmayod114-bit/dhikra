class_name AmbientBounceProbe
extends Node

## Unreal Engine 5 Lumen Lite Indirect Bounce Simulator equivalent for Redot 4.5 Mobile.
## Modulates ambient hemispherical ground bounce colors based on sun angle and terrain tone,
## filling dark shadows under arches, balconies, and rooftops without GPU performance loss.

@export var environment: Environment
@export var sun_light: DirectionalLight3D
@export var ground_albedo_color: Color = Color(0.85, 0.68, 0.48) # Warm sand/limestone tone
@export var sky_albedo_color: Color = Color(0.55, 0.72, 0.95)   # Desert sky tone
@export var bounce_intensity: float = 0.65

func _ready() -> void:
	name = "AmbientBounceProbe"

func _process(_delta: float) -> void:
	if not environment or not sun_light:
		return

	# Calculate sun angle relative to ground (downward dot product)
	var sun_forward: Vector3 = -sun_light.global_transform.basis.z.normalized()
	var sun_altitude_dot: float = maxf(sun_forward.dot(Vector3.DOWN), 0.0)

	# Calculate bounced ambient light color
	var ambient_ground := ground_albedo_color * sun_altitude_dot * bounce_intensity
	var ambient_sky := sky_albedo_color * (0.4 + sun_altitude_dot * 0.6)
	var blended_ambient := ambient_sky.lerp(ambient_ground, 0.35)

	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = blended_ambient
	environment.ambient_light_energy = lerpf(0.4, 0.85, sun_altitude_dot)
