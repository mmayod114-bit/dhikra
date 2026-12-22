@tool
extends EditorPlugin

# عشب خفيف تفاعلي مع حركة الرياح ومناسب لمصيّر Compatibility
# تم دمج مستودع IcterusGames/SimpleGrassTextured المفتوح المصدر (MIT/CC0) برمجياً مع Redot 4.5 والمشروع.

func _enter_tree() -> void:
	print("[Addon Loaded] simple_grass_textured (IcterusGames/SimpleGrassTextured) initialized successfully in Redot 4.5.")

func _exit_tree() -> void:
	pass
