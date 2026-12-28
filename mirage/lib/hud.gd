class_name Hud
extends Control
## لوحات واجهة اللعب: خامة 9-شرائح وأشرطة مقطّعة. الخامة من tools/gen_buttons.py.

const GOLD := Color(0.93, 0.76, 0.40)
const TEAL := Color(0.36, 0.88, 0.82)
const RED := Color(0.95, 0.35, 0.28)

static var _box: StyleBoxTexture

var font: Font
var hp := 100.0
var heat := 0.0
var focus := 0
var weapon := ""
var target := ""
var contract := ""
var _trail := 100.0 # أثر الضرر المتأخر
var _state := []

static func panel(ci: CanvasItem, r: Rect2, alpha := 1.0) -> void:
	if _box == null:
		_box = StyleBoxTexture.new()
		_box.texture = load("res://assets/ui/panel.png")
		_box.set_texture_margin_all(30.0)
	_box.modulate_color = Color(1, 1, 1, alpha)
	ci.draw_style_box(_box, r.grow(8.0))

static func text(ci: CanvasItem, f: Font, p: Vector2, s: String, w: float, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_RIGHT) -> void:
	ci.draw_string_outline(f, p, s, align, w, size, 4, Color(0, 0, 0, 0.75 * col.a))
	ci.draw_string(f, p, s, align, w, size, col)

func _ready() -> void:
	position = Vector2(16, 104)
	size = Vector2(480, 102)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func tick(dt: float) -> void:
	_trail = maxf(hp, move_toward(_trail, hp, dt * 28.0))
	var s := [int(hp), int(_trail), int(heat), focus, weapon, target, contract]
	if s != _state:
		_state = s
		queue_redraw()

func _bar(y: float, v: float, trail: float, col: Color, label: String) -> void:
	for i in 20:
		var x := 14.0 + i * 13.0
		var q := PackedVector2Array([Vector2(x + 4, y), Vector2(x + 15, y), Vector2(x + 11, y + 11), Vector2(x, y + 11)])
		var fill := Color(1, 1, 1, 0.09)
		if i * 5.0 < v:
			fill = col
		elif i * 5.0 < trail:
			fill = Color(1.0, 0.9, 0.75, 0.8)
		draw_colored_polygon(q, fill)
	text(self, font, Vector2(282, y + 11), "%s %d%%" % [label, int(v)], 92, 14, Color(0.95, 0.97, 0.94))

func _draw() -> void:
	panel(self, Rect2(0, 0, 480, 100))
	_bar(12.0, hp, _trail, RED if hp < 30.0 else TEAL, "الدرع")
	_bar(32.0, heat, 0.0, RED if heat > 80.0 else GOLD, "الحرارة")
	text(self, font, Vector2(380, 24), weapon, 88, 13, GOLD)
	for i in 3:
		var c := Vector2(398 + i * 26, 38)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8), c + Vector2(-8, 0)]),
			TEAL if i < focus else Color(1, 1, 1, 0.14))
	draw_line(Vector2(14, 52), Vector2(466, 52), Color(GOLD, 0.35), 1.0)
	text(self, font, Vector2(14, 69), contract, 452, 15, Color(1, 1, 1))
	text(self, font, Vector2(14, 90), target.trim_prefix("  |  "), 452, 13, Color(0.8, 0.88, 0.95))
