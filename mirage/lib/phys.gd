class_name Phys
extends RefCounted

const LAYER_WORLD: int = 1
const LAYER_PLAYER: int = 2
const LAYER_INTERACTIVE: int = 4
const LAYER_PUSHABLE: int = 8
const LAYER_BREAKABLE: int = 16
const LAYER_PROBE: int = 32
const LAYER_AGENT: int = 64

const MASK_DEFAULT: int = 1 | 2 | 4 | 8 | 16
const MASK_PLAYER: int = 1 | 4 | 8 | 16 | 32
const MASK_PUSHABLE: int = 1 | 2 | 8 | 16
const MASK_PROBE: int = 1 | 4 | 8 | 16

static func make_static_box(parent: Node, size: Vector3, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = MASK_DEFAULT
	body.position = pos
	body.rotation = rot
	
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	
	parent.add_child(body)
	return body

static func make_pushable(parent: Node, mesh_instance: Node3D, mass_val: float, size: Vector3) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = mass_val
	body.collision_layer = LAYER_PUSHABLE
	body.collision_mask = MASK_PUSHABLE
	body.axis_lock_angular_x = true
	body.axis_lock_angular_z = true
	body.continuous_cd = true
	body.can_sleep = true
	body.sleeping = true
	
	var mat := PhysicsMaterial.new()
	mat.friction = 0.6
	mat.bounce = 0.05
	body.physics_material_override = mat
	
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	
	if mesh_instance:
		body.add_child(mesh_instance)
		mesh_instance.position = Vector3.ZERO
		
	parent.add_child(body)
	return body

static func clamp_velocity(vel: Vector3, max_speed: float) -> Vector3:
	if vel.length_squared() > max_speed * max_speed:
		return vel.normalized() * max_speed
	return vel
