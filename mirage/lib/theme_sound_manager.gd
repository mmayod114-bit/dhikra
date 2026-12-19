class_name ThemeSoundManager
extends Node

## Godot 4.8 Interactive UI Theme Sounds port for Redot 4.5.
## Automatically attaches Hover, Focus, and Pressed SFX to UI buttons
## throughout the scene tree without requiring manual script wiring.

@export var hover_sfx: AudioStream
@export var pressed_sfx: AudioStream
@export var focus_sfx: AudioStream

var _audio_player: AudioStreamPlayer

func _ready() -> void:
	name = "ThemeSoundManager"
	_audio_player = AudioStreamPlayer.new()
	_audio_player.bus = &"SFX"
	add_child(_audio_player)
	
	# Recursively attach to all buttons in parent
	_wire_buttons(get_parent())

func _wire_buttons(node: Node) -> void:
	if not is_instance_valid(node):
		return

	if node is BaseButton:
		var btn := node as BaseButton
		btn.mouse_entered.connect(_play_sound.bind(hover_sfx))
		btn.pressed.connect(_play_sound.bind(pressed_sfx))
		btn.focus_entered.connect(_play_sound.bind(focus_sfx))

	for child in node.get_children():
		_wire_buttons(child)

func _play_sound(stream: AudioStream) -> void:
	if stream and is_instance_valid(_audio_player):
		_audio_player.stream = stream
		_audio_player.play()
