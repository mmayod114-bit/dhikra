class_name PushableInteractable
extends RigidBody3D

signal state_changed(old_state: int, new_state: int)
signal message(text: String)

enum State { LOCKED, CLOSED, OPENING, OPEN, CLOSING, BROKEN, ACTIVE, COMPLETED }

@export var mass_value: float = 50.0
@export var size_bounds: Vector3 = Vector3(1, 1, 1)

var current_state: State = State.ACTIVE
var is_busy: bool = false
var _col_shape: CollisionShape3D

func _ready() -> void:
	collision_layer = Phys.LAYER_PUSHABLE
	collision_mask = Phys.MASK_PUSHABLE
	mass = mass_value
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	continuous_cd = true
	can_sleep = true
	
	var mat := PhysicsMaterial.new()
	mat.friction = 0.5
	mat.bounce = 0.0
	physics_material_override = mat
	
	_col_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size_bounds
	_col_shape.shape = box
	add_child(_col_shape)
	
	add_to_group("interactables")
	add_to_group("pushables")

func can_interact(_by: Node3D) -> bool:
	return current_state == State.ACTIVE and not is_busy

func get_interaction_prompt() -> String:
	return "دفع الجسم"

func interact(by: Node3D) -> bool:
	if not can_interact(by):
		return false
	if sleeping:
		sleeping = false
	emit_signal("message", "جاري دفع الكتلة")
	return true
