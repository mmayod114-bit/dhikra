extends Control
var g
func _process(_d: float) -> void:
	queue_redraw()
func _draw() -> void:
	if g != null:
		g.draw_hud(self)
