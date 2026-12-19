class_name AutoFitLabel
extends Label

## Godot 4.8 "Resize Font to Fit" equivalent for Redot 4.5.
## Automatically calculates the optimal font size to fit text within the label's
## bounding rectangle between min_font_size and max_font_size without text clipping.

@export var min_font_size: int = 12
@export var max_font_size: int = 42
@export var auto_fit_on_text_change: bool = true

func _ready() -> void:
	clip_text = true
	resized.connect(_on_resized)
	fit_font_to_bounds()

func set_fit_text(new_text: String) -> void:
	text = new_text
	if auto_fit_on_text_change:
		fit_font_to_bounds()

func _on_resized() -> void:
	fit_font_to_bounds()

## Calculates and applies the best font size.
func fit_font_to_bounds() -> void:
	if text.is_empty():
		return

	var available_width: float = size.x
	var available_height: float = size.y
	if available_width <= 2.0 or available_height <= 2.0:
		return

	var font: Font = get_theme_font("font")
	if not font:
		return

	var optimal_size: int = min_font_size
	
	# Binary search or step scan for optimal font size
	var low: int = min_font_size
	var high: int = max_font_size

	while low <= high:
		var mid: int = int((low + high) / 2.0)
		var text_sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, mid)
		
		if text_sz.x <= available_width and text_sz.y <= available_height:
			optimal_size = mid
			low = mid + 1 # Try larger size
		else:
			high = mid - 1 # Too large, reduce

	add_theme_font_size_override("font_size", optimal_size)
