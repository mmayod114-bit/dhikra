class_name MechLegIKSolver
extends Node3D

## Unreal Engine Control Rig / TwoBoneIK equivalent for Redot 4.5.
## Analytical 2-Bone Inverse Kinematics solver for mechanical legs/limbs.
## Calculates hip & knee angles to snap mech feet to terrain elevation and slopes.

@export var upper_leg_length: float = 1.0
@export var lower_leg_length: float = 1.0
@export var ray_mask: int = 1 ## Layer 1: Static world geometry
@export var max_reach_margin: float = 0.98

@export var hip_node: Node3D
@export var knee_node: Node3D
@export var foot_node: Node3D

var _ray_params: PhysicsRayQueryParameters3D
var target_foot_position: Vector3 = Vector3.ZERO
var is_grounded: bool = false

func _ready() -> void:
	name = "MechLegIKSolver"
	_ray_params = PhysicsRayQueryParameters3D.new()
	_ray_params.collision_mask = ray_mask
	_ray_params.collide_with_bodies = true
	_ray_params.collide_with_areas = false

## Solves 2-Bone IK analytical trigonometry given a root position and target position.
static func solve_two_bone_ik(root_pos: Vector3, target_pos: Vector3, pole_dir: Vector3, l1: float, l2: float) -> Dictionary:
	var res := {"hip_rot": Quaternion.IDENTITY, "knee_angle": 0.0, "valid": false}
	
	var dir := target_pos - root_pos
	var dist: float = dir.length()
	var max_dist: float = (l1 + l2) * 0.99
	
	if dist <= 0.0001:
		return res
		
	var clamped_dist: float = clampf(dist, absf(l1 - l2) + 0.01, max_dist)
	
	# Cosine rule for knee angle
	var cos_knee: float = (l1 * l1 + l2 * l2 - clamped_dist * clamped_dist) / (2.0 * l1 * l2)
	cos_knee = clampf(cos_knee, -1.0, 1.0)
	var knee_angle: float = PI - acos(cos_knee)
	
	# Cosine rule for hip angle adjustment
	var cos_hip: float = (l1 * l1 + clamped_dist * clamped_dist - l2 * l2) / (2.0 * l1 * clamped_dist)
	cos_hip = clampf(cos_hip, -1.0, 1.0)
	var hip_angle_adj: float = acos(cos_hip)
	
	var forward := dir.normalized()
	var right := forward.cross(pole_dir).normalized()
	if right.length_squared() < 0.001:
		right = forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward).normalized()
	
	var base_basis := Basis(right, up, -forward)
	var hip_adj_basis := Basis(right, hip_angle_adj)
	
	res["hip_rot"] = (base_basis * hip_adj_basis).get_rotation_quaternion()
	res["knee_angle"] = knee_angle
	res["valid"] = true
	return res

## Raycasts ground space and updates hip/knee transforms.
func update_leg_ik(space: PhysicsDirectSpaceState3D, rest_foot_world_pos: Vector3) -> void:
	if not space or not is_instance_valid(hip_node) or not is_instance_valid(knee_node) or not is_instance_valid(foot_node):
		return

	_ray_params.from = rest_foot_world_pos + Vector3(0.0, 0.8, 0.0)
	_ray_params.to = rest_foot_world_pos + Vector3(0.0, -1.2, 0.0)

	var hit: Dictionary = space.intersect_ray(_ray_params)
	if not hit.is_empty():
		target_foot_position = hit.position
		is_grounded = true
	else:
		target_foot_position = rest_foot_world_pos
		is_grounded = false

	var ik_res: Dictionary = solve_two_bone_ik(hip_node.global_position, target_foot_position, -hip_node.global_transform.basis.z, upper_leg_length, lower_leg_length)
	if ik_res["valid"]:
		hip_node.global_quaternion = ik_res["hip_rot"]
		knee_node.rotation.x = ik_res["knee_angle"]
