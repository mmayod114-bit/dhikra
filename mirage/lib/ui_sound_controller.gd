class_name UIInteractionSoundController
extends Node

## UI Interaction Sound Controller (Godot 4.8 Theme Sound port & enhancement for Redot 4.5).
## Automatically connects to all buttons/controls within a UI tree to play non-musical,
## mechanical feedback sound effects (hover, focus, pressed) without manual per-button code.

@export var root_ui_node: Control
@export var click_sound: AudioStream
@export var hover_sound: AudioStream
@export var focus_sound: AudioStream

var _audio_player: AudioStreamPlayer

func _ready() -> void:
	name = "UIInteractionSoundController"
	_audio_player = AudioStreamPlayer.new()
	_audio_player.bus = &"Master"
	add_child(_audio_player)

	var target := root_ui_node if is_instance_valid(root_ui_node) else get_parent() as Control
	if is_instance_valid(target):
		bind_ui_tree(target)

func bind_ui_tree(node: Node) -> void:
	if node is BaseButton:
		var btn := node as BaseButton
		btn.pressed.connect(func(): _play_sfx(click_sound))
		btn.mouse_entered.connect(func(): _play_sfx(hover_sound))
		btn.focus_entered.connect(func(): _play_sfx(focus_sound))

	for child in node.get_children():
		bind_ui_tree(child)

func _play_sfx(stream: AudioStream) -> void:
	if not stream:
		return
	_audio_player.stream = stream
	_audio_player.pitch_scale = randf_range(0.96, 1.04) # Slight mechanical variation
	_audio_player.play()
