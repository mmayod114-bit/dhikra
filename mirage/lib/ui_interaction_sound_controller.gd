class_name UIInteractionSoundController
extends Node

# نظام تشغيل المؤثرات الصوتية الواجهاتية التلقائي بدون كود مكرر
# يربط أزرار القوائم بأصوات ميكانيكية عند الضغط والتمرير.

@export var click_sound: AudioStream
@export var hover_sound: AudioStream
@export var target_container: Node

func _ready() -> void:
	var container := target_container if target_container != null else get_parent()
	if container != null:
		_bind_buttons(container)

func _bind_buttons(root: Node) -> void:
	for child in root.get_children():
		if child is BaseButton:
			var btn := child as BaseButton
			btn.pressed.connect(_on_button_pressed)
			btn.mouse_entered.connect(_on_button_hovered)
		_bind_buttons(child)

func _on_button_pressed() -> void:
	if click_sound != null:
		var player := AudioStreamPlayer.new()
		player.stream = click_sound
		player.bus = &"UI"
		add_child(player)
		player.play()
		player.finished.connect(player.queue_free)

func _on_button_hovered() -> void:
	if hover_sound != null:
		var player := AudioStreamPlayer.new()
		player.stream = hover_sound
		player.bus = &"UI"
		add_child(player)
		player.play()
		player.finished.connect(player.queue_free)
