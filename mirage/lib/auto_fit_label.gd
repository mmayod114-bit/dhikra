class_name AutoFitLabel
extends Label

# عقدة النص التكيفي التلقائي (Resize Font to Fit)
# تضبط حجم الخط والخطوط العربية تلقائياً لتناسب شاشات الموبايل المتنوعة دون اقتطاع.

@export var max_font_size: int = 32
@export var min_font_size: int = 12

func _ready() -> void:
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clip_text = true
	resized.connect(_adjust_font_size)

func _adjust_font_size() -> void:
	if text.is_empty():
		return

	var current_size := max_font_size
	add_theme_font_size_override("font_size", current_size)
	
	# تقليص الحجم تدريجياً حتى يتناسب النص مع أبعاد الحاوية
	while current_size > min_font_size:
		var line_count := get_line_count()
		var font := get_theme_font("font")
		var text_height := line_count * font.get_height(current_size)
		if text_height <= size.y:
			break
		current_size -= 1
		add_theme_font_size_override("font_size", current_size)
