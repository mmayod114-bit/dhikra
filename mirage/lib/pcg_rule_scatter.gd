class_name PCGRuleScatter
extends Node3D

## Unreal Engine PCG (Procedural Content Generation) equivalent for Redot 4.5.
## Rule-based environment, prop, and rock scattering using Physics space queries
## and FastNoiseLite sampling for organic, high-performance world detailing.

@export var density: float = 0.5
@export var max_slope_degrees: float = 35.0
@export var min_elevation: float = -10.0
@export var max_elevation: float = 100.0
@export var collision_mask: int = 1 ## Layer 1: Static geometry

@export var mesh_resource: Mesh
@export var multimesh_instance: MultiMeshInstance3D

var _noise: FastNoiseLite
var _ray_params: PhysicsRayQueryParameters3D

func _ready() -> void:
	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	_noise.frequency = 0.05
	
	_ray_params = PhysicsRayQueryParameters3D.new()
	_ray_params.collision_mask = collision_mask
	_ray_params.collide_with_bodies = true
	_ray_params.collide_with_areas = false

## Generates procedural placements within bounds using rule evaluation.
func generate_scatter(area_center: Vector3, area_extent: Vector3, count: int) -> int:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if not space or not mesh_resource:
		return 0

	var transforms: Array[Transform3D] = []
	var half_ext := area_extent * 0.5
	var attempts: int = count * 2

	for i in range(attempts):
		if transforms.size() >= count:
			break

		var rand_x: float = randf_range(-half_ext.x, half_ext.x)
		var rand_z: float = randf_range(-half_ext.z, half_ext.z)
		var sample_pos := area_center + Vector3(rand_x, area_extent.y, rand_z)

		# 1. Noise density rule
		var noise_val: float = (_noise.get_noise_2d(sample_pos.x, sample_pos.z) + 1.0) * 0.5
		if noise_val > density:
			continue

		# 2. Physics Raycast ground snap
		_ray_params.from = sample_pos
		_ray_params.to = sample_pos + Vector3(0.0, -area_extent.y * 2.0, 0.0)
		var hit: Dictionary = space.intersect_ray(_ray_params)

		if hit.is_empty():
			continue

		var hit_pos: Vector3 = hit.position
		var hit_normal: Vector3 = hit.normal

		# 3. Elevation rule
		if hit_pos.y < min_elevation or hit_pos.y > max_elevation:
			continue

		# 4. Slope angle rule
		var slope_deg: float = rad_to_deg(acos(clampf(hit_normal.dot(Vector3.UP), -1.0, 1.0)))
		if slope_deg > max_slope_degrees:
			continue

		# Build valid transform with random yaw rotation and scale variation
		var yaw: float = randf_range(0.0, TAU)
		var rot_basis := Basis(Vector3.UP, yaw)
		
		# Align slightly with surface normal
		var align_axis := Vector3.UP.cross(hit_normal).normalized()
		var align_angle := acos(clampf(Vector3.UP.dot(hit_normal), -1.0, 1.0))
		if align_axis.length_squared() > 0.001:
			rot_basis = Basis(align_axis, align_angle * 0.5) * rot_basis

		var scale_factor: float = randf_range(0.85, 1.25)
		var final_xform := Transform3D(rot_basis.scaled(Vector3.ONE * scale_factor), hit_pos)
		transforms.append(final_xform)

	# Update or create MultiMesh
	if not multimesh_instance:
		multimesh_instance = MultiMeshInstance3D.new()
		add_child(multimesh_instance)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh_resource
	mm.instance_count = transforms.size()

	for idx in range(transforms.size()):
		mm.set_instance_transform(idx, transforms[idx])

	multimesh_instance.multimesh = mm
	return transforms.size()
