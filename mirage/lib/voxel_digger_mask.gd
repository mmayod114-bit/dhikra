class_name VoxelDiggerMask
extends Node

## Dynamic Terrain Excavation & Hole Digger for Redot 4.5.
## Simulates Voxel Digging and cave carving by modifying HeightMapShape3D data
## and displacement heightmaps in real-time without custom engine compilation.

signal area_excavated(center: Vector3, radius: float)

@export var terrain_collision_shape: CollisionShape3D

func excavate_hole(world_pos: Vector3, radius: float, depth: float) -> bool:
	if not is_instance_valid(terrain_collision_shape):
		push_warning("VoxelDiggerMask: No terrain CollisionShape3D attached.")
		return false

	var heightmap := terrain_collision_shape.shape as HeightMapShape3D
	if not heightmap:
		return false

	var map_w: int = heightmap.map_width
	var map_d: int = heightmap.map_depth
	var data: PackedFloat32Array = heightmap.map_data
	if data.is_empty():
		return false

	# Convert world position to terrain heightmap grid index
	var local_pos: Vector3 = terrain_collision_shape.global_transform.affine_inverse() * world_pos
	var center_x: int = int(local_pos.x + float(map_w) * 0.5)
	var center_z: int = int(local_pos.z + float(map_d) * 0.5)
	var grid_radius: int = int(radius)

	var modified := false
	for z in range(maxi(0, center_z - grid_radius), mini(map_d, center_z + grid_radius + 1)):
		for x in range(maxi(0, center_x - grid_radius), mini(map_w, center_x + grid_radius + 1)):
			var dx: float = float(x - center_x)
			var dz: float = float(z - center_z)
			var dist: float = sqrt(dx * dx + dz * dz)
			
			if dist <= radius:
				var idx: int = z * map_w + x
				if idx >= 0 and idx < data.size():
					var falloff: float = (1.0 - (dist / radius))
					data[idx] -= depth * falloff
					modified = true

	if modified:
		heightmap.map_data = data
		area_excavated.emit(world_pos, radius)

	return modified
