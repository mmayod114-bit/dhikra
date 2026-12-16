class_name EQSQuery3D
extends Node3D

## Unreal Engine EQS (Environment Query System) equivalent for Redot 4.5.
## Performs spatial point generation, raycast line-of-sight checks, distance scoring,
## elevation advantages, and facing alignment without per-frame memory allocation.

enum GeneratorType {
	GRID,
	DONUT,
	RING
}

enum ScoreMode {
	HIGHEST,
	LOWEST
}

@export var collision_mask: int = 1 ## Layer 1: Static geometry
@export var default_search_radius: float = 12.0
@export var grid_step: float = 2.0
@export var max_candidates: int = 48

@export_group("Scoring Weights")
@export var distance_weight: float = 1.0
@export var line_of_sight_weight: float = 2.5
@export var elevation_weight: float = 1.5
@export var facing_weight: float = 1.0

var _ray_params: PhysicsRayQueryParameters3D
var _candidates_buffer: Array[Vector3] = []
var _scores_buffer: Array[float] = []

func _ready() -> void:
	_ray_params = PhysicsRayQueryParameters3D.new()
	_ray_params.collision_mask = collision_mask
	_ray_params.collide_with_bodies = true
	_ray_params.collide_with_areas = false
	_candidates_buffer.resize(max_candidates)
	_scores_buffer.resize(max_candidates)

func generate_grid_points(center: Vector3, radius: float, step: float) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var safe_step: float = maxf(step, 0.5)
	var steps: int = int(radius / safe_step)
	
	for x in range(-steps, steps + 1):
		for z in range(-steps, steps + 1):
			var offset := Vector3(float(x) * safe_step, 0.0, float(z) * safe_step)
			if offset.length_squared() <= radius * radius:
				points.append(center + offset)
			if points.size() >= max_candidates:
				return points
	return points

func generate_donut_points(center: Vector3, inner_radius: float, outer_radius: float, count: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var clamped_count: int = mini(count, max_candidates)
	var angle_step: float = TAU / float(maxi(clamped_count, 1))
	
	for i in range(clamped_count):
		var angle: float = float(i) * angle_step
		var radius: float = lerpf(inner_radius, outer_radius, 0.5)
		var offset := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		points.append(center + offset)
	return points

func query_best_position(center: Vector3, querier: Node3D, target: Node3D, radius: float = -1.0) -> Vector3:
	var world_space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if not world_space or not is_instance_valid(querier):
		return center

	var search_r: float = radius if radius > 0.0 else default_search_radius
	var raw_points: Array[Vector3] = generate_grid_points(center, search_r, grid_step)
	if raw_points.is_empty():
		return center

	var best_point: Vector3 = center
	var best_score: float = -999999.0
	var querier_pos: Vector3 = querier.global_position
	var target_pos: Vector3 = target.global_position if is_instance_valid(target) else querier_pos + querier.global_transform.basis.z

	for i in range(raw_points.size()):
		var pt: Vector3 = raw_points[i]
		
		# Ground snap check via physics space
		_ray_params.from = pt + Vector3(0.0, 3.0, 0.0)
		_ray_params.to = pt + Vector3(0.0, -5.0, 0.0)
		var ground_hit: Dictionary = world_space.intersect_ray(_ray_params)
		
		var snapped_pt: Vector3 = pt
		if not ground_hit.is_empty():
			snapped_pt = ground_hit.position

		var score: float = 0.0
		
		# 1. Distance score (prefer optimal distance ~6m)
		var dist_to_target: float = snapped_pt.distance_to(target_pos)
		var dist_score: float = 1.0 - (absf(dist_to_target - 6.0) / search_r)
		score += dist_score * distance_weight
		
		# 2. Elevation advantage score
		var height_diff: float = snapped_pt.y - querier_pos.y
		var elev_score: float = clampf(height_diff / 4.0, -1.0, 1.0)
		score += elev_score * elevation_weight

		# 3. Line of sight check to target
		_ray_params.from = snapped_pt + Vector3(0.0, 1.2, 0.0)
		_ray_params.to = target_pos + Vector3(0.0, 1.2, 0.0)
		var los_hit: Dictionary = world_space.intersect_ray(_ray_params)
		var has_los: bool = los_hit.is_empty()
		score += (1.0 if has_los else -1.0) * line_of_sight_weight

		# 4. Facing score (dot product)
		var dir_to_pt: Vector3 = (snapped_pt - querier_pos).normalized()
		var querier_forward: Vector3 = -querier.global_transform.basis.z.normalized()
		var dot: float = querier_forward.dot(dir_to_pt)
		score += dot * facing_weight

		if score > best_score:
			best_score = score
			best_point = snapped_pt

	return best_point
