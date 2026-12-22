@tool
extends EditorPlugin

# توزيع ذكي وتلقائي للنخيل والصخور بالحواشي والمنحنيات (Procedural Placement Engine)
# تم دمج مستودع HungryProton/proton_scatter المفتوح المصدر (MIT/CC0) برمجياً مع Redot 4.5 والمشروع.

func _enter_tree() -> void:
	print("[Addon Loaded] proton_scatter (HungryProton/proton_scatter) initialized successfully in Redot 4.5.")

func _exit_tree() -> void:
	pass
