class_name ActionLockStateMachine
extends Node

## Unreal-style Action Locking & State Machine for Redot 4.5.
## Prevents state corruption, spamming, clipping, or input overlapping during 
## animations (climbing, parkour, doors, chests, pushables, abilities).

signal state_changed(previous_state: StringName, new_state: StringName)
signal action_locked(action_name: StringName, duration: float)
signal action_unlocked(action_name: StringName)

@export var initial_state: StringName = &"IDLE"
@export var debug_mode: bool = false

var _current_state: StringName = &""
var _is_locked: bool = false
var _lock_reason: StringName = &""
var _lock_timer: float = 0.0
var _valid_states: Dictionary = {
	&"IDLE": true,
	&"MOVE": true,
	&"AIR": true,
	&"CLIMB": true,
	&"PARKOUR": true,
	&"INTERACT": true,
	&"PUSH": true,
	&"DISABLED": true
}

func _ready() -> void:
	_current_state = initial_state

func _process(delta: float) -> void:
	if _is_locked:
		_lock_timer -= delta
		if _lock_timer <= 0.0:
			unlock_action()

func get_current_state() -> StringName:
	return _current_state

func is_locked() -> bool:
	return _is_locked

func get_lock_reason() -> StringName:
	return _lock_reason

func lock_action(reason: StringName, duration: float) -> bool:
	if _is_locked and _lock_reason != reason:
		if debug_mode:
			push_warning("ActionLock: Already locked by [%s], cannot lock for [%s]" % [_lock_reason, reason])
		return false
	
	_is_locked = true
	_lock_reason = reason
	_lock_timer = maxf(duration, 0.01)
	action_locked.emit(reason, _lock_timer)
	return true

func unlock_action() -> void:
	if not _is_locked:
		return
	var old_reason: StringName = _lock_reason
	_is_locked = false
	_lock_reason = &""
	_lock_timer = 0.0
	action_unlocked.emit(old_reason)

func transition_to(new_state: StringName, force_unlock: bool = false) -> bool:
	if force_unlock:
		unlock_action()

	if _is_locked:
		if debug_mode:
			push_warning("StateTransition: Rejected transition to [%s] while locked by [%s]" % [new_state, _lock_reason])
		return false

	if not _valid_states.has(new_state):
		push_error("StateTransition: Invalid state [%s]" % [new_state])
		return false

	if _current_state == new_state:
		return true

	var old: StringName = _current_state
	_current_state = new_state
	state_changed.emit(old, _current_state)
	return true
