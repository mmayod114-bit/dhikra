class_name UIInteractionSoundController
extends Node

# متحكم أصوات تفاعل الواجهات التلقائي (UI Sound Controller)
# يربط المؤثرات الصوتية غير الموسيقية بجميع أزرار القوائم تلقائياً.

@export var click_sound: AudioStream
@export var hover_sound: AudioStream

func _ready() -> void:
	_connect_ui_nodes(get_tree().root)

func _connect_ui_nodes(node: Node) -> void:
	if node is BaseButton:
		var btn := node as BaseButton
		if not btn.pressed.is_connected(_on_button_pressed):
			btn.pressed.connect(_on_button_pressed)
	
	for child in node.get_children():
		_connect_ui_nodes(child)

func _on_button_pressed() -> void:
	if click_sound != null:
		var player := AudioStreamPlayer.new()
		player.stream = click_sound
		player.bus = &"SFX"
		add_child(player)
		player.play()
		player.finished.connect(player.queue_free)
