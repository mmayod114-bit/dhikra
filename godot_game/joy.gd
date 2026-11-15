extends Control
# مؤشر عصا الحركة (دائرة خافتة) يظهر عند اللمس
var o := Vector2.ZERO
var v := Vector2.ZERO
var on := false
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
func _draw() -> void:
	if not on: return
	draw_arc(o, 70.0, 0, TAU, 40, Color(1, 0.85, 0.55, 0.35), 3.0)
	draw_circle(o + v * 70.0, 26.0, Color(1, 0.85, 0.55, 0.45))
