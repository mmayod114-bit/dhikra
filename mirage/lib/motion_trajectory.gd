class_name MotionTrajectory
extends Node

## Unreal Engine 5 Motion Matching & Trajectory Prediction equivalent for Redot 4.5.
## Predicts future mech positions (+0.2s, +0.4s, +0.8s), measures ground slope inclination,
## and provides smooth trajectory data to eliminate foot sliding and give AAAA movement weight.

@export var sample_history_count: int = 10
@export var prediction_seconds: float = 0.8
@export var ground_ray_mask: int = 1 ## Layer 1 static world geometry

var _history_positions: Array[Vector3] = []
var _history_times: Array[float] = []
var _target_node: Node3D = null

var predicted_pos_200ms: Vector3 = Vector3.ZERO
var predicted_pos_400ms: Vector3 = Vector3.ZERO
var predicted_pos_800ms: Vector3 = Vector3.ZERO
var ground_normal: Vector3 = Vector3.UP
var slope_angle_degrees: float = 0.0

var _ray_params: PhysicsRayQueryParameters3D

func _ready() -> void:
	_target_node = get_parent() as Node3D
	_ray_params = PhysicsRayQueryParameters3D.new()
	_ray_params.collision_mask = ground_ray_mask
	_ray_params.collide_with_bodies = true
	_ray_params.collide_with_areas = false

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_target_node):
		return

	var current_pos: Vector3 = _target_node.global_position
	var current_time: float = Time.get_ticks_msec() / 1000.0

	_history_positions.append(current_pos)
	_history_times.append(current_time)

	while _history_positions.size() > sample_history_count:
		_history_positions.remove_at(0)
		_history_times.remove_at(0)

	_update_trajectory_predictions(current_pos)
	_update_ground_slope(current_pos)

func _update_trajectory_predictions(current_pos: Vector3) -> void:
	if _history_positions.size() < 2:
		predicted_pos_200ms = current_pos
		predicted_pos_400ms = current_pos
		predicted_pos_800ms = current_pos
		return

	var count: int = _history_positions.size()
	var dt: float = _history_times[count - 1] - _history_times[count - 2]
	if dt <= 0.0001:
		return

	var current_velocity: Vector3 = (_history_positions[count - 1] - _history_positions[count - 2]) / dt

	# Linear extrapolation with dampening to prevent overshoot during hard stops
	var damp_200: float = 0.95
	var damp_400: float = 0.85
	var damp_800: float = 0.70

	predicted_pos_200ms = current_pos + (current_velocity * 0.2 * damp_200)
	predicted_pos_400ms = current_pos + (current_velocity * 0.4 * damp_400)
	predicted_pos_800ms = current_pos + (current_velocity * 0.8 * damp_800)

func _update_ground_slope(current_pos: Vector3) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if not space:
		return

	_ray_params.from = current_pos + Vector3(0, 0.5, 0)
	_ray_params.to = current_pos + Vector3(0, -1.5, 0)

	var hit: Dictionary = space.intersect_ray(_ray_params)
	if not hit.is_empty():
		ground_normal = hit.normal
		slope_angle_degrees = rad_to_deg(acos(clampf(ground_normal.dot(Vector3.UP), -1.0, 1.0)))
	else:
		ground_normal = Vector3.UP
		slope_angle_degrees = 0.0

func get_trajectory_heading() -> Vector3:
	var dir: Vector3 = predicted_pos_400ms - (_target_node.global_position if is_instance_valid(_target_node) else Vector3.ZERO)
	dir.y = 0.0
	return dir.normalized()
