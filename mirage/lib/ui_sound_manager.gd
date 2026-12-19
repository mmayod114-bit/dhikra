class_name UISoundManager
extends Node

## Godot 4.8 Interactive UI Audio backport & enhancement for Redot 4.5.
## Automatically injects mechanical sound effects (hover, click, focus) into all
## BaseButton instances within a UI tree without requiring custom code per button.

@export var click_sound: AudioStream
@export var hover_sound: AudioStream
@export var focus_sound: AudioStream
@export var sfx_bus: StringName = &"SFX"

var _click_player: AudioStreamPlayer
var _hover_player: AudioStreamPlayer
var _focus_player: AudioStreamPlayer

func _ready() -> void:
	name = "UISoundManager"
	_setup_audio_players()
	_bind_ui_tree(get_parent())

func _setup_audio_players() -> void:
	_click_player = AudioStreamPlayer.new()
	_click_player.bus = sfx_bus
	_click_player.stream = click_sound
	add_child(_click_player)

	_hover_player = AudioStreamPlayer.new()
	_hover_player.bus = sfx_bus
	_hover_player.stream = hover_sound
	add_child(_hover_player)

	_focus_player = AudioStreamPlayer.new()
	_focus_player.bus = sfx_bus
	_focus_player.stream = focus_sound
	add_child(_focus_player)

func _bind_ui_tree(root: Node) -> void:
	if not is_instance_valid(root):
		return
	
	var buttons := root.find_children("*", "BaseButton", true, false)
	if root is BaseButton:
		buttons.append(root)

	for b in buttons:
		var btn := b as BaseButton
		if not is_instance_valid(btn):
			continue
		
		btn.pressed.connect(_on_button_pressed)
		btn.mouse_entered.connect(_on_button_hovered)
		btn.focus_entered.connect(_on_button_focused)

func _on_button_pressed() -> void:
	if is_instance_valid(_click_player) and _click_player.stream:
		_click_player.pitch_scale = randf_range(0.96, 1.04)
		_click_player.play()

func _on_button_hovered() -> void:
	if is_instance_valid(_hover_player) and _hover_player.stream:
		_hover_player.pitch_scale = randf_range(0.98, 1.02)
		_hover_player.play()

func _on_button_focused() -> void:
	if is_instance_valid(_focus_player) and _focus_player.stream:
		_focus_player.play()
