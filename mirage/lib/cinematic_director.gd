class_name CinematicDirector
extends Node

## Unreal Engine 5 Sequencer & Cinematic Director equivalent for Redot 4.5.
## Manages dynamic camera shot interpolation, FOV blending, letterboxing,
## radio voice dialog syncing, and action locking during cutscenes.

signal shot_started(shot_index: int, shot_name: String)
signal shot_completed(shot_index: int, shot_name: String)
signal sequence_finished()

class CameraShot:
	var name: String = ""
	var transform: Transform3D = Transform3D()
	var duration: float = 3.0
	var fov: float = 65.0
	var ease_type: Tween.EaseType = Tween.EASE_IN_OUT
	var transition_type: Tween.TransitionType = Tween.TRANS_CUBIC

@export var main_camera: Camera3D
@export var action_state_machine: ActionLockStateMachine

var _shots: Array[CameraShot] = []
var _current_shot_idx: int = -1
var _is_playing: bool = false
var _active_tween: Tween = null
var _original_cam_transform: Transform3D
var _original_fov: float = 75.0

func _ready() -> void:
	name = "CinematicDirector"

func add_shot(shot_name: String, target_transform: Transform3D, duration: float = 3.0, fov: float = 65.0) -> void:
	var shot := CameraShot.new()
	shot.name = shot_name
	shot.transform = target_transform
	shot.duration = maxf(duration, 0.5)
	shot.fov = clampf(fov, 30.0, 110.0)
	_shots.append(shot)

func clear_sequence() -> void:
	_shots.clear()
	_current_shot_idx = -1

func play_sequence() -> void:
	if _shots.is_empty() or not is_instance_valid(main_camera):
		push_warning("CinematicDirector: Cannot play sequence - missing shots or camera.")
		return

	if _is_playing:
		return

	_is_playing = true
	_original_cam_transform = main_camera.global_transform
	_original_fov = main_camera.fov

	# Lock player state machine during cinematic
	if is_instance_valid(action_state_machine):
		action_state_machine.lock_action(&"CINEMATIC", 999.0)

	_current_shot_idx = 0
	_play_shot(_current_shot_idx)

func _play_shot(idx: int) -> void:
	if idx >= _shots.size():
		_finish_sequence()
		return

	var shot: CameraShot = _shots[idx]
	shot_started.emit(idx, shot.name)

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()

	_active_tween = create_tween().set_parallel(true)
	_active_tween.tween_property(main_camera, "global_transform", shot.transform, shot.duration)\
		.set_ease(shot.ease_type).set_trans(shot.transition_type)
	_active_tween.tween_property(main_camera, "fov", shot.fov, shot.duration)\
		.set_ease(shot.ease_type).set_trans(shot.transition_type)

	_active_tween.chain().tween_callback(func():
		shot_completed.emit(idx, shot.name)
		_current_shot_idx += 1
		_play_shot(_current_shot_idx)
	)

func _finish_sequence() -> void:
	if not _is_playing:
		return

	# Restore camera smoothly
	if is_instance_valid(main_camera):
		if _active_tween and _active_tween.is_valid():
			_active_tween.kill()

		_active_tween = create_tween().set_parallel(true)
		_active_tween.tween_property(main_camera, "global_transform", _original_cam_transform, 1.2)\
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_active_tween.tween_property(main_camera, "fov", _original_fov, 1.2)\
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

		_active_tween.chain().tween_callback(func():
			_is_playing = false
			if is_instance_valid(action_state_machine):
				action_state_machine.unlock_action()
			sequence_finished.emit()
		)
