class_name AutoFitLabel
extends Label

## Godot 4.8 "Resize Font to Fit" backport & enhancement for Redot 4.5.
## Automatically calculates the optimal font size to prevent text truncation
## across mobile screen resolutions, supporting Arabic text and UI containers.

@export var min_font_size: int = 11
@export var max_font_size: int = 36
@export var auto_fit_on_text_change: bool = true

var _is_fitting: bool = false

func _ready() -> void:
	if auto_fit_on_text_change:
		item_rect_changed.connect(fit_text_to_bounds)
	fit_text_to_bounds()

func set_text_and_fit(new_text: String) -> void:
	text = new_text
	fit_text_to_bounds()

func fit_text_to_bounds() -> void:
	if _is_fitting or text.is_empty():
		return
	
	_is_fitting = true
	var avail_width: float = size.x
	var avail_height: float = size.y
	if avail_width <= 2.0 or avail_height <= 2.0:
		_is_fitting = false
		return

	var font: Font = get_theme_font("font")
	if not font:
		_is_fitting = false
		return

	# Binary search optimal font size
	var low: int = min_font_size
	var high: int = max_font_size
	var best_size: int = min_font_size

	while low <= high:
		var mid: int = (low + high) / 2
		var string_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, mid)
		
		# Allow single-line or multi-line fit check
		var fits: bool = false
		if autowrap_mode != TextServer.AUTOWRAP_OFF:
			var multiline_size: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, avail_width, mid)
			fits = (multiline_size.y <= avail_height)
		else:
			fits = (string_size.x <= avail_width and string_size.y <= avail_height)

		if fits:
			best_size = mid
			low = mid + 1
		else:
			high = mid - 1

	add_theme_font_size_override("font_size", best_size)
	_is_fitting = false
