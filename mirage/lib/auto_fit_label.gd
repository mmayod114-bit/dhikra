class_name AutoFitLabel
extends Label

## AutoFitLabel module (Godot 4.8 Resize Font to Fit enhancement for Redot 4.5).
## Automatically scales the font size down/up smoothly to fit inside its bounding box
## without clipping Arabic text or breaking UI layouts on varying mobile screen resolutions.

@export var min_font_size: int = 12
@export var max_font_size: int = 42
@export var padding_pixels: float = 6.0

func _ready() -> void:
	clip_text = true
	item_rect_changed.connect(_on_rect_changed)
	_fit_font()

func _set(property: StringName, value: Variant) -> bool:
	if property == &"text":
		text = str(value)
		_fit_font()
		return true
	return false

func _on_rect_changed() -> void:
	_fit_font()

func _fit_font() -> void:
	if text.is_empty():
		return

	var font: Font = get_theme_font(&"font")
	if not font:
		return

	var available_width: float = maxf(size.x - padding_pixels * 2.0, 10.0)
	var available_height: float = maxf(size.y - padding_pixels * 2.0, 10.0)

	var low: int = min_font_size
	var high: int = max_font_size
	var optimal_size: int = min_font_size

	# Binary search to find highest font size that fits bounding box cleanly
	while low <= high:
		var mid: int = (low + high) / 2
		var string_size: Vector2 = font.get_string_size(text, horizontal_alignment, -1, mid)
		
		if string_size.x <= available_width and string_size.y <= available_height:
			optimal_size = mid
			low = mid + 1
		else:
			high = mid - 1

	add_theme_font_size_override(&"font_size", optimal_size)
