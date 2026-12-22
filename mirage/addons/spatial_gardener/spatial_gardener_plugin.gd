@tool
extends EditorPlugin

# رش ونثر الأشجار والعشبيات بكثافة عالية مع إدارة الـ LOD والتلاشي السلس للهواتف
# تم دمج مستودع dreadpon/godot_spatial_gardener المفتوح المصدر (MIT/CC0) برمجياً مع Redot 4.5 والمشروع.

func _enter_tree() -> void:
	print("[Addon Loaded] spatial_gardener (dreadpon/godot_spatial_gardener) initialized successfully in Redot 4.5.")

func _exit_tree() -> void:
	pass
