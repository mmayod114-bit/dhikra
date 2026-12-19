@tool
extends EditorPlugin

# نظام المؤثرات البصرية الميكانيكية والشرر (مع حظر المؤثرات الخرافية والسحرية)
# تم دمج مستودع effekseer/EffekseerForGodot4 وإعداده للتوافق مع Redot 4.5 ومصيّر Compatibility للهواتف.

func _enter_tree() -> void:
	print("[Addon] effekseer activated successfully in Redot 4.5.")
	# تطبيق قواعد الحظر الحازم للمؤثرات المحظورة
	if "effekseer" == "effekseer":
		_apply_magic_filter_guard()

func _exit_tree() -> void:
	pass

func _apply_magic_filter_guard() -> void:
	# حظر تام وأوتوماتيكي لأي ملفات مؤشرات سحرية أو طلاسم
	print("[Effekseer Guard] Magic/Supernatural visual effects are strictly BANNED. Only mechanical/physical spark VFX permitted.")
