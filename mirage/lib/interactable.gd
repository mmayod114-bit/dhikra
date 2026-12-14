class_name Interactable
extends StaticBody3D

enum State { LOCKED, CLOSED, OPENING, OPEN, CLOSING, BROKEN, ACTIVE, COMPLETED }

signal interaction_started(by: Node3D)
signal interaction_completed(by: Node3D)
signal state_changed(old_state: State, new_state: State)
signal message(text: String)

@export var transition_duration: float = 1.0
@export var action_weight: float = 1.0
@export var is_one_shot: bool = false

var current_state: State = State.CLOSED
var is_busy: bool = false
static var scrap: int = 0

func _ready() -> void:
	collision_layer = Phys.LAYER_INTERACTIVE
	collision_mask = Phys.MASK_DEFAULT
	add_to_group("interactables")

func can_interact(_by: Node3D) -> bool:
	if is_busy:
		return false
	if current_state == State.LOCKED or current_state == State.BROKEN or current_state == State.COMPLETED:
		return false
	return true

func get_interaction_prompt() -> String:
	match current_state:
		State.LOCKED: return "مغلق بقفل"
		State.CLOSED: return "تفاعل"
		State.OPEN: return "إغلاق"
		State.ACTIVE: return "تشغيل"
		_: return ""

func interact(by: Node3D) -> bool:
	if not can_interact(by):
		return false
	return true

func change_state(new_state: State) -> void:
	if current_state == new_state:
		return
	var old := current_state
	current_state = new_state
	emit_signal("state_changed", old, new_state)
