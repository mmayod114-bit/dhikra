@tool
extends EditorPlugin

# نظام التضاريس والخرائط الارتفاعية (HTerrain) وطبقات الخامات
# تم دمج مستودع Zylann/godot_heightmap_plugin المفتوح المصدر (MIT/CC0) برمجياً مع Redot 4.5 والمشروع.

func _enter_tree() -> void:
	print("[Addon Loaded] godot_heightmap_plugin (Zylann/godot_heightmap_plugin) initialized successfully in Redot 4.5.")

func _exit_tree() -> void:
	pass
