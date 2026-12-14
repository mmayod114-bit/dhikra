class_name DoorInteractable
extends Interactable

@export var open_angle_deg: float = 90.0
@export var required_key: String = ""
@export var closed_collision_node: CollisionShape3D

var _is_open: bool = false
var _pivot_node: Node3D

func _ready() -> void:
	super._ready()
	_pivot_node = self
	if current_state == State.CLOSED and closed_collision_node:
		closed_collision_node.disabled = false

func can_interact(by: Node3D) -> bool:
	if not super.can_interact(by):
		return false
	if current_state == State.LOCKED:
		if required_key != "":
			emit_signal("message", "الباب يحتاج إلى مفتاح مطابق")
		return false
	return true

func get_interaction_prompt() -> String:
	if current_state == State.LOCKED:
		return "مغلق (يلزم مفتاح)"
	return "فتح الباب" if not _is_open else "إغلاق الباب"

func interact(by: Node3D) -> bool:
	if not can_interact(by):
		return false
	
	is_busy = true
	emit_signal("interaction_started", by)
	
	if not _is_open:
		change_state(State.OPENING)
		if closed_collision_node:
			closed_collision_node.disabled = true
		
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		var target_rad := deg_to_rad(open_angle_deg)
		tw.tween_property(_pivot_node, "rotation:y", target_rad, transition_duration)
		await tw.finished
		
		_is_open = true
		change_state(State.OPEN)
	else:
		change_state(State.CLOSING)
		
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_pivot_node, "rotation:y", 0.0, transition_duration)
		await tw.finished
		
		_is_open = false
		if closed_collision_node:
			closed_collision_node.disabled = false
		change_state(State.CLOSED)
	
	is_busy = false
	emit_signal("interaction_completed", by)
	return true
