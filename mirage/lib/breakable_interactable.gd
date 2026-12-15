class_name BreakableInteractable
extends Interactable

@export var break_impulse_threshold: float = 5.0
@export var debris_scene: PackedScene
@export var sound_effect: AudioStream
@export var visual_mesh: Node3D

var _audio_player: AudioStreamPlayer3D

func _ready() -> void:
	super._ready()
	collision_layer = Phys.LAYER_BREAKABLE
	collision_mask = Phys.MASK_DEFAULT
	
	_audio_player = AudioStreamPlayer3D.new()
	_audio_player.bus = &"SFX"
	if sound_effect:
		_audio_player.stream = sound_effect
	add_child(_audio_player)

func can_interact(by: Node3D) -> bool:
	return current_state == State.CLOSED or current_state == State.ACTIVE

func get_interaction_prompt() -> String:
	return "تحطيم"

func interact(by: Node3D) -> bool:
	if not can_interact(by):
		return false
	break_object()
	return true

func break_object() -> void:
	if current_state == State.BROKEN or current_state == State.COMPLETED:
		return
		
	change_state(State.BROKEN)
	emit_signal("interaction_started", self)
	
	if sound_effect and is_instance_valid(_audio_player):
		var ap := _audio_player
		var gp := global_position
		remove_child(ap)
		get_tree().current_scene.add_child(ap)
		ap.global_position = gp
		ap.play()
		ap.finished.connect(ap.queue_free)
		
	if visual_mesh:
		visual_mesh.visible = false
		
	if debris_scene:
		var debris_instance := debris_scene.instantiate() as Node3D
		if debris_instance:
			get_tree().current_scene.add_child(debris_instance)
			debris_instance.global_transform = global_transform
			
			var timer := get_tree().create_timer(5.0)
			timer.timeout.connect(debris_instance.queue_free)
			
	change_state(State.COMPLETED)
	emit_signal("interaction_completed", self)
	
	var cleanup_timer := get_tree().create_timer(0.2)
	cleanup_timer.timeout.connect(queue_free)
