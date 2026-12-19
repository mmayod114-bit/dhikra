class_name AutoFitLabel
extends Label

# عقدة النص التكيفي التلقائي (Resize Font to Fit) لضمان التوافق المطلق مع شاشات الهواتف
# تمنع اقتطاع النصوص العربية وتضمن ظهور الواجهة بأعلى احترافية AAAA.

@export var min_font_size: int = 12
@export var max_font_size: int = 48
@export var auto_fit_enabled: bool = true

func _ready() -> void:
	item_rect_changed.connect(_on_size_changed)
	if auto_fit_enabled:
		_fit_text()

func _on_size_changed() -> void:
	if auto_fit_enabled:
		_fit_text()

func _fit_text() -> void:
	if text.is_empty():
		return
		
	var font_ref := get_theme_font("font")
	if font_ref == null:
		return

	var available_width := size.x
	var available_height := size.y
	if available_width <= 0 or available_height <= 0:
		return

	var low := min_font_size
	var high := max_font_size
	var best_size := low

	while low <= high:
		var mid := (low + high) / 2
		var string_size := font_ref.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, mid)
		
		if string_size.x <= available_width and string_size.y <= available_height:
			best_size = mid
			low = mid + 1
		else:
			high = mid - 1

	add_theme_font_size_override("font_size", best_size)
