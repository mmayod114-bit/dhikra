class_name BuoyantBody
extends Node

@export var water_surface_path: NodePath
@export var buoyancy_points: Array[Vector3] = [
	Vector3(-1.0, 0.0, -1.0),
	Vector3(1.0, 0.0, -1.0),
	Vector3(-1.0, 0.0, 1.0),
	Vector3(1.0, 0.0, 1.0)
]
@export var sub_merged_depth: float = 1.0
@export var buoyancy_force: float = 15.0
@export var linear_damping: float = 1.5
@export var angular_damping: float = 2.0

var _rigid_body: RigidBody3D
var _water_surface: WaterSurface
var _time_accumulator: float = 0.0

func _ready() -> void:
	_rigid_body = get_parent() as RigidBody3D
	if not _rigid_body:
		return
	
	if not water_surface_path.is_empty():
		_water_surface = get_node_or_null(water_surface_path) as WaterSurface

func _physics_process(delta: float) -> void:
	if not _rigid_body or not _water_surface:
		return
	
	_time_accumulator += delta
	var current_time := _time_accumulator
	
	var global_transform_rb: Transform3D = _rigid_body.global_transform
	var lin_vel: Vector3 = _rigid_body.linear_velocity
	var ang_vel: Vector3 = _rigid_body.angular_velocity
	
	_rigid_body.linear_velocity = lin_vel * (1.0 - linear_damping * delta)
	_rigid_body.angular_velocity = ang_vel * (1.0 - angular_damping * delta)
	
	for local_point in buoyancy_points:
		var world_point: Vector3 = global_transform_rb * local_point
		var water_y: float = _water_surface.get_height(Vector2(world_point.x, world_point.z), current_time)
		
		var depth: float = water_y - world_point.y
		if depth > 0.0:
			var displacement: float = clampf(depth / sub_merged_depth, 0.0, 1.0)
			var upward_force_magnitude: float = displacement * buoyancy_force * 9.81 * delta
			var applied_force: Vector3 = Vector3(0.0, upward_force_magnitude, 0.0)
			
			_rigid_body.apply_force(applied_force, world_point - _rigid_body.global_position)
