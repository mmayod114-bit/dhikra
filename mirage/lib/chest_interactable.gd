class_name ChestInteractable
extends Interactable

@export var scrap_reward: int = 15
@export var lid_node: Node3D
@export var open_angle_x_deg: float = -75.0

func _ready() -> void:
	super._ready()
	if current_state == State.COMPLETED:
		if lid_node:
			lid_node.rotation.x = deg_to_rad(open_angle_x_deg)

func can_interact(by: Node3D) -> bool:
	if not super.can_interact(by):
		return false
	if current_state == State.COMPLETED:
		return false
	return true

func get_interaction_prompt() -> String:
	if current_state == State.COMPLETED:
		return "الصندوق فارغ"
	return "فتح الصندوق"

func interact(by: Node3D) -> bool:
	if not can_interact(by):
		return false
		
	is_busy = true
	emit_signal("interaction_started", by)
	change_state(State.OPENING)
	
	if lid_node:
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var target_rad := deg_to_rad(open_angle_x_deg)
		tw.tween_property(lid_node, "rotation:x", target_rad, transition_duration)
		await tw.finished
	
	Interactable.scrap += scrap_reward
	emit_signal("message", "تم العثور على خردة معدنية")
	
	change_state(State.COMPLETED)
	is_busy = false
	emit_signal("interaction_completed", by)
	return true
