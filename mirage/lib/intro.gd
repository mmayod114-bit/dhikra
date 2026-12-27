class_name Intro
extends CanvasLayer
## شاشة تحميل بحلقات متداخلة، ثم تنبيه الحساسية الضوئية، ثم القائمة الرئيسية فوق العالم الحي.

var hud: CanvasItem
var _art: Control
var _menu: VBoxContainer
var _t := 0.0
var _hidden: Array = []

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_art = Control.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.draw.connect(_paint)
	add_child(_art)
	_menu = VBoxContainer.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_menu.position = Vector2(60, -90)
	_menu.add_theme_constant_override("separation", 14)
	_menu.visible = false
	add_child(_menu)
	_item("متابعة", _close)
	_item("مهمة جديدة", func():
		DirAccess.remove_absolute(Board.SAVE)
		get_tree().paused = false
		get_tree().reload_current_scene())
	_item("المؤشرات: ظاهرة", func():
		if hud != null:
			hud.visible = not hud.visible
			(_menu.get_child(2) as Button).text = "المؤشرات: " + ("ظاهرة" if hud.visible else "مخفية"))
	get_tree().paused = true
	# تُخفى مؤشرات اللعب خلف القائمة (طبقة السينما 0 تبقى)
	for l: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if l != self and l.layer > 0 and l.visible:
			l.visible = false
			_hidden.append(l)

func _item(t: String, on: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(300, 52)
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_hover_color", Color(0.3, 0.95, 0.9))
	b.pressed.connect(on)
	_menu.add_child(b)

func _close() -> void:
	for l in _hidden:
		if is_instance_valid(l):
			l.visible = true
	get_tree().paused = false
	queue_free()

func _process(dt: float) -> void:
	_t += minf(dt, 0.1)
	_menu.visible = _t > 5.0
	_art.queue_redraw()

func _paint() -> void:
	var s := _art.size
	var f := ThemeDB.fallback_font
	if _t < 5.0:
		_art.draw_rect(Rect2(Vector2.ZERO, s), Color(0.015, 0.018, 0.025))
	if _t < 2.6:
		var c := s * 0.5
		for i in 4:
			var r := 40.0 + i * 18.0
			var a := _t * (2.4 - i * 0.45) * (1 if i % 2 == 0 else -1) + i
			var col := Color(0.25, 0.95, 0.9) if i % 2 == 0 else Color(0.95, 0.78, 0.35)
			_art.draw_arc(c, r, a, a + PI * (1.2 - i * 0.15), 48, col, 5.0 - i * 0.7, true)
			_art.draw_arc(c, r, a + PI * 1.35, a + PI * 1.65, 16, col * Color(1, 1, 1, 0.4), 2.0, true)
		_art.draw_line(Vector2(c.x - 160, s.y - 60), Vector2(c.x - 160 + 320 * _t / 2.6, s.y - 60), Color(0.95, 0.78, 0.35), 2.0)
	elif _t < 5.0:
		var a := clampf(minf((_t - 2.6) * 2.0, (5.0 - _t) * 2.0), 0.0, 1.0)
		_art.draw_string(f, Vector2(0, s.y * 0.45), "تنبيه: تحتوي اللعبة على ومضات ضوئية قد تؤثر على ذوي الحساسية الضوئية.", HORIZONTAL_ALIGNMENT_CENTER, s.x, 22, Color(1, 1, 1, a))
		_art.draw_string(f, Vector2(0, s.y * 0.55), "استرح كل ساعة.", HORIZONTAL_ALIGNMENT_CENTER, s.x, 18, Color(1, 1, 1, a * 0.6))
	else:
		for i in 12: # تعتيم متدرج من جهة القائمة
			_art.draw_rect(Rect2(0, 0, s.x * (0.22 + i * 0.03), s.y), Color(0.02, 0.025, 0.035, 0.09))
		_art.draw_string(f, Vector2(70, s.y * 0.22), "المنقِّب", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color(0.95, 0.78, 0.35))
		_art.draw_line(Vector2(70, s.y * 0.22 + 18), Vector2(330, s.y * 0.22 + 18), Color(0.25, 0.95, 0.9), 2.0)
