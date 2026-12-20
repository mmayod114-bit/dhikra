class_name TerrainSculptBrush
extends Node

## Runtime/Editor Terrain Sculpting Brush equivalent for Redot 4.5.
## Provides real-time terrain raising, lowering, smoothing, and flattening
## on HeightMapShape3D and terrain meshes without external C++ plugins.

enum SculptMode {
	RAISE,
	LOWER,
	SMOOTH,
	FLATTEN
}

@export var mode: SculptMode = SculptMode.RAISE
@export var brush_radius: float = 4.0
@export var brush_strength: float = 2.0
@export var target_flatten_height: float = 0.0

func apply_sculpt(terrain_shape: CollisionShape3D, hit_world_pos: Vector3, delta: float) -> void:
	if not is_instance_valid(terrain_shape):
		return

	var hmap := terrain_shape.shape as HeightMapShape3D
	if not hmap:
		return

	var map_w: int = hmap.map_width
	var map_d: int = hmap.map_depth
	var data: PackedFloat32Array = hmap.map_data
	if data.is_empty():
		return

	var local_pos: Vector3 = terrain_shape.global_transform.affine_inverse() * hit_world_pos
	var center_x: int = int(local_pos.x + float(map_w) * 0.5)
	var center_z: int = int(local_pos.z + float(map_d) * 0.5)
	var r: int = int(brush_radius)

	for z in range(maxi(0, center_z - r), mini(map_d, center_z + r + 1)):
		for x in range(maxi(0, center_x - r), mini(map_w, center_x + r + 1)):
			var dx: float = float(x - center_x)
			var dz: float = float(z - center_z)
			var dist: float = sqrt(dx * dx + dz * dz)

			if dist <= brush_radius:
				var idx: int = z * map_w + x
				if idx >= 0 and idx < data.size():
					var factor: float = (1.0 - (dist / brush_radius)) * brush_strength * delta
					match mode:
						SculptMode.RAISE:
							data[idx] += factor
						SculptMode.LOWER:
							data[idx] -= factor
						SculptMode.FLATTEN:
							data[idx] = lerpf(data[idx], target_flatten_height, clampf(factor, 0.0, 1.0))
						SculptMode.SMOOTH:
							data[idx] = lerpf(data[idx], (data[idx] + target_flatten_height) * 0.5, 0.1)

	hmap.map_data = data
