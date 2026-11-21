extends CanvasLayer
# دفتر التحصيل: قائمة بنمط الصفحة (تبويبات + قائمة يمين + صفحة تفصيل)
var main: Node
var left: VBoxContainer
var page: RichTextLabel
var title_l: Label
var tab_btns: Array = []
const TABS := ["الخريطة", "دفتر التحصيل", "السجل والمهام", "الحقيبة والعتاد", "الإعدادات والسكينة"]
const INK := Color(0.2, 0.12, 0.06)
const PAPER := Color(0.9, 0.82, 0.66)

func _sb(c: Color, r := 10, bc := Color(0.55, 0.4, 0.2), bw := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = bc
	s.set_border_width_all(bw)
	s.set_corner_radius_all(r)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func setup(m: Node, tab: int) -> void:
	main = m
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var th := Theme.new()
	th.default_font = Gov.font
	root.theme = th
	add_child(root)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = PAPER
	root.add_child(bg)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 18
	vb.offset_right = -18
	vb.offset_top = 10
	vb.offset_bottom = -10
	vb.add_theme_constant_override("separation", 10)
	root.add_child(vb)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 6)
	vb.add_child(tabs)
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", INK)
		b.add_theme_color_override("font_hover_color", Color(0.5, 0.3, 0.05))
		b.add_theme_stylebox_override("normal", _sb(Color(0, 0, 0, 0), 6, Color(0, 0, 0, 0), 0))
		b.add_theme_stylebox_override("hover", _sb(Color(0.5, 0.35, 0.15, 0.15), 6, Color(0, 0, 0, 0), 0))
		b.add_theme_stylebox_override("pressed", _sb(Color(0.5, 0.35, 0.15, 0.3), 6, Color(0, 0, 0, 0), 0))
		var k := i
		b.pressed.connect(func(): show_tab(k))
		tabs.add_child(b)
		tab_btns.append(b)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	vb.add_child(body)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(300, 0)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = 0.9
	body.add_child(sc)
	left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	sc.add_child(left)
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_stretch_ratio = 1.3
	pc.add_theme_stylebox_override("panel", _sb(Color(0.96, 0.9, 0.76), 14, Color(0.5, 0.35, 0.15), 3))
	body.add_child(pc)
	var pv := VBoxContainer.new()
	pc.add_child(pv)
	title_l = Label.new()
	title_l.add_theme_font_size_override("font_size", 28)
	title_l.add_theme_color_override("font_color", INK)
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(title_l)
	page = RichTextLabel.new()
	page.bbcode_enabled = true
	page.fit_content = false
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.text_direction = Control.TEXT_DIRECTION_RTL
	page.add_theme_font_size_override("normal_font_size", 21)
	page.add_theme_color_override("default_color", INK)
	pv.add_child(page)
	var back := Button.new()
	back.text = "رجوع"
	back.add_theme_font_size_override("font_size", 22)
	back.add_theme_color_override("font_color", Color(0.98, 0.9, 0.7))
	back.add_theme_stylebox_override("normal", _sb(Color(0.32, 0.22, 0.11), 22, Color(0.82, 0.64, 0.34), 2))
	back.add_theme_stylebox_override("hover", _sb(Color(0.4, 0.28, 0.14), 22, Color(0.82, 0.64, 0.34), 2))
	back.add_theme_stylebox_override("pressed", _sb(Color(0.4, 0.28, 0.14), 22, Color(0.82, 0.64, 0.34), 2))
	back.pressed.connect(close)
	vb.add_child(back)
	show_tab(tab)

func close() -> void:
	main.call("book_closed")
	queue_free()

func _item(text: String, detail: String, locked := false, act := Callable()) -> void:
	var b := Button.new()
	b.text = ("🔒  " if locked else "") + text
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.custom_minimum_size = Vector2(0, 58)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	var c := Color(0.36, 0.3, 0.24) if locked else Color(0.3, 0.2, 0.1)
	b.add_theme_stylebox_override("normal", _sb(c, 8))
	b.add_theme_stylebox_override("hover", _sb(c.lightened(0.15), 8, Color(0.9, 0.7, 0.35)))
	b.add_theme_stylebox_override("pressed", _sb(c.lightened(0.25), 8, Color(0.9, 0.7, 0.35)))
	b.pressed.connect(func():
		page.text = "[right]" + detail + "[/right]"
		title_l.text = text
		if act.is_valid():
			act.call())
	left.add_child(b)

func _slider(text: String, mn: float, mx: float, val: float, cb: Callable) -> void:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _sb(Color(0.3, 0.2, 0.1), 8))
	var v := VBoxContainer.new()
	pc.add_child(v)
	var l := Label.new()
	l.text = "%s: %.2f" % [text, val]
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	v.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = 0.05
	s.value = val
	s.custom_minimum_size = Vector2(0, 36)
	s.value_changed.connect(func(x: float):
		l.text = "%s: %.2f" % [text, x]
		cb.call(x))
	v.add_child(s)
	left.add_child(pc)

func show_tab(t: int) -> void:
	for i in tab_btns.size():
		(tab_btns[i] as Button).add_theme_color_override("font_color", Color(0.55, 0.3, 0.0) if i == t else INK)
	for c in left.get_children():
		c.queue_free()
	page.text = ""
	title_l.text = TABS[t]
	var m := main
	match t:
		0:
			var dist: Array = m.get("DISTRICTS")
			var done: Array = [false, m.get("gate_open"), m.get("radio_done"), m.get("astro_done"), m.get("st_fixed"), false, m.get("h3_open"), m.get("fl_done"), m.get("mr_done"), m.get("pl_done"), m.get("lib_done")]
			for i in dist.size():
				var pos: Vector3 = dist[i][2]
				_item(("%d. %s%s" % [i + 1, dist[i][0], "  ✔" if done[i] else ""]), "المهمة: " + str(dist[i][1]) + "\n\nاضغط لتنتقل إلى الحيّ.", false, func():
					(m.get("player") as Node3D).global_position = pos
					close())
		1:
			var ms: Array = m.get("MS")
			var seen: Dictionary = m.get("ms_seen")
			for i in ms.size():
				var tx: String = str(ms[i][1])
				if seen.has(i):
					_item("صحيفة %d: %s…" % [i + 1, tx.substr(0, 20)], tx)
				else:
					_item("صحيفة %d" % [i + 1], "لم تُدوَّن بعد. اقترب من المخطوطة في الحيّ.", true)
			if m.get("bc_got"):
				_item("حديث مبثوث: إنما الأعمال بالنيات", str(m.get("bc_text")))
			else:
				_item("حديث مبثوث", "قف عند محطة الاستماع في الشارع حين تمرّ المركبة الإذاعية.", true)
		2:
			var q := [
				["حيّ الوراقين: أعد الماء إلى الآلة", m.get("gate_open")],
				["سوق الموازين: اضبط تردد الراديو", m.get("radio_done")],
				["المرصد: اصطفّ حلقات الأسطرلاب", m.get("astro_done")],
				["الشوارع: اضبط إشارات المرور", m.get("st_fixed")]]
			for e in q:
				_item(("✔ " if e[1] else "◻ ") + str(e[0]), "الحالة: " + ("أُنجزت" if e[1] else "قيد التنفيذ"))
		3:
			var g := [
				["دفتر المخطوطات [س]", "يحفظ ما دوّنته من الصحائف."],
				["الفانوس الموجّه [ق]", "يُفعَّل في فصل الأقبية."],
				["عصا الرحلة [ط]", "تُفعَّل في فصل لاحق."],
				["العدسة البلورية [ع]", "تُفعَّل في فصل لاحق."],
				["ريشة الحبر [ر]", "تُفعَّل في فصل لاحق."],
				["الأسطرلاب [ف]", "تفاعل عند الأسطرلاب في المرصد."],
				["المفتاح الميكانيكي [م]", "يدوّر التروس والصمامات القريبة."],
				["الصافرة [ص]", "تُفعَّل في فصل لاحق."]]
			for e in g:
				_item(e[0], e[1])
		4:
			_slider("حساسية اللمس والنظر", 0.3, 2.5, float(m.get("sens")), func(x): m.call("set_sens", x))
			_slider("حجم الأزرار", 0.7, 1.5, float(m.get("ui_scale")), func(x): m.call("set_ui_scale", x))
			_item("الجودة: " + str((m.get("QN") as Array)[int(m.get("quality"))]), "اضغط لتغيير جودة الرسم.", false, func():
				m.call("cycle_quality")
				show_tab(4))
			_item("المدينة (للمواقيت): " + str(Gov.CITIES[Gov.city][0]), "اضغط لتغيير المدينة.", false, func():
				m.call("cycle_city")
				show_tab(4))
