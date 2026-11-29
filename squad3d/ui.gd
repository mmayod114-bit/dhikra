extends Control
# واجهة القوائم: رئيسية / اختيار الخريطة / إعدادات / إيقاف مؤقت
var g
var screen := "none"
var gold := Color(0.95, 0.78, 0.35)
var cream := Color(0.95, 0.92, 0.84)
var knob: ImageTexture
const MAPS := [
	{"id": 3, "n": "الهضاب الصحراوية", "d": "تلال وصخور ومسارات ترابية"},
	{"id": 6, "n": "الوديان الصخرية", "d": "ممرات ضيقة وقمم عالية"},
	{"id": 9, "n": "المدينة المهجورة", "d": "شوارع ومبانٍ وأزقة"},
]

func _ready() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	theme = Theme.new()
	theme.default_font = g.font
	theme.default_font_size = 28
	knob = _make_knob()
	if Engine.has_meta("skip_menu"):
		Engine.remove_meta("skip_menu")
		_show("brief")
	else:
		_show("main")

func _make_knob() -> ImageTexture:
	var im := Image.create(56, 56, false, Image.FORMAT_RGBA8)
	for y in 56:
		for x in 56:
			var d := Vector2(x - 27.5, y - 27.5).length()
			if d < 20.0:
				im.set_pixel(x, y, gold)
			elif d < 26.0:
				im.set_pixel(x, y, Color(0.1, 0.1, 0.1, 0.9))
	return ImageTexture.create_from_image(im)

func open_pause() -> void:
	_show("pause")

func _sb(bg: Color, border := Color(0, 0, 0, 0), bw := 0, r := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(r)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 8
	return s

func _lbl(t: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4 if size > 40 else 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _btn(t: String, cb: Callable, primary := false, h := 72) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", 30)
	var bg := Color(0.95, 0.78, 0.35, 0.95) if primary else Color(0.16, 0.18, 0.2, 0.92)
	var fg := Color(0.1, 0.08, 0.04) if primary else cream
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_stylebox_override("normal", _sb(bg, gold if not primary else Color(1, 0.92, 0.6), 2, 12))
	b.add_theme_stylebox_override("hover", _sb(bg.lightened(0.12), Color(1, 0.92, 0.6), 2, 12))
	b.add_theme_stylebox_override("pressed", _sb(bg.darkened(0.2), Color(1, 0.92, 0.6), 3, 12))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(cb)
	b.pressed.connect(g.ui_click)
	b.pivot_offset = Vector2(200, h / 2.0)
	b.button_down.connect(func(): create_tween().tween_property(b, "scale", Vector2(0.97, 0.97), 0.06))
	b.button_up.connect(func(): create_tween().tween_property(b, "scale", Vector2.ONE, 0.08))
	return b

func _clear() -> void:
	for c in get_children():
		c.queue_free()

func _fade_in(nodes: Array) -> void:
	var tw := create_tween().set_parallel(true)
	for i in nodes.size():
		var n: Control = nodes[i]
		n.modulate.a = 0.0
		tw.tween_property(n, "modulate:a", 1.0, 0.28).set_delay(i * 0.06)

func _dim(a: float) -> void:
	var d := ColorRect.new()
	d.color = Color(0.02, 0.03, 0.04, a)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(d)

func _side_panel() -> VBoxContainer:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.06, 0.88)
	bg.anchor_left = 0.62
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)
	var edge := ColorRect.new()
	edge.color = gold
	edge.anchor_left = 0.62
	edge.anchor_right = 0.62
	edge.anchor_bottom = 1.0
	edge.offset_left = -3
	add_child(edge)
	var mc := MarginContainer.new()
	mc.anchor_left = 0.62
	mc.anchor_right = 1.0
	mc.anchor_bottom = 1.0
	for k in ["left", "right"]:
		mc.add_theme_constant_override("margin_" + k, 44)
	mc.add_theme_constant_override("margin_top", 26)
	mc.add_theme_constant_override("margin_bottom", 22)
	add_child(mc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	mc.add_child(vb)
	return vb

func _center_panel(w: float) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.07, 0.08, 0.95), gold, 3, 18))
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.custom_minimum_size = Vector2(w, 0)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(pc)
	var mc := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + k, 22)
	pc.add_child(mc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	mc.add_child(vb)
	return vb

func _show(s: String) -> void:
	screen = s
	_clear()
	visible = s != "none"
	g.menu_open = s != "none"
	if g.hud != null:
		g.hud.visible = (s == "none" or s == "pause")
	match s:
		"main":
			_main()
		"maps":
			_maps()
		"settings":
			_settings()
		"pause":
			_pause()
		"brief":
			_brief()
		"army":
			_army()

func _main() -> void:
	_dim(0.12)
	var vb := _side_panel()
	var items: Array = []
	var t := _lbl("فرقة الآليات", 66, gold)
	vb.add_child(t)
	items.append(t)
	var st := _lbl("عمليات مدرّعة بلا مشاة", 22, Color(0.75, 0.7, 0.6))
	vb.add_child(st)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 10)
	vb.add_child(sp)
	var lab := "تابع — العملية %d" % (g.op % 3 + 1) if g.op > 0 else "ابدأ الحملة"
	for e in [[lab, _start, true], ["الحظيرة والجيش", func(): _show("army"), false], ["اختيار الخريطة", func(): g.menu_from_main = true; _show("maps"), false], ["الإعدادات", func(): g.menu_from_main = true; _show("settings"), false], ["خروج", func(): get_tree().quit(), false]]:
		var b := _btn(e[0], e[1], e[2])
		vb.add_child(b)
		items.append(b)
	var sp2 := Control.new()
	sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp2)
	vb.add_child(_lbl("مستوى الترقية %d" % g.lvl, 20, Color(0.6, 1, 0.6)))
	_fade_in(items)

func _start() -> void:
	_show("brief")

func _maps() -> void:
	_dim(0.82)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 14)
	root.offset_top = 20
	root.offset_bottom = -20
	add_child(root)
	root.add_child(_lbl("اختر ساحة المعركة", 44, gold))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 22)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(hb)
	var cards: Array = []
	for m in MAPS:
		var sel: bool = g.cur_mid == m.id
		var c := Button.new()
		c.custom_minimum_size = Vector2(340, 360)
		c.add_theme_stylebox_override("normal", _sb(Color(0.1, 0.11, 0.12, 0.95), gold if sel else Color(0.4, 0.38, 0.3), 4 if sel else 2, 16))
		c.add_theme_stylebox_override("hover", _sb(Color(0.14, 0.15, 0.16, 0.95), gold, 3, 16))
		c.add_theme_stylebox_override("pressed", _sb(Color(0.08, 0.09, 0.1, 0.95), gold, 4, 16))
		c.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 12
		v.offset_right = -12
		v.offset_top = 12
		v.offset_bottom = -12
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 8)
		c.add_child(v)
		var tr := TextureRect.new()
		var path := "res://art/ms_%d.jpg" % m.id
		if ResourceLoader.exists(path):
			tr.texture = load(path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.custom_minimum_size = Vector2(0, 190)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tr)
		v.add_child(_lbl(m.n, 32, gold))
		v.add_child(_lbl(m.d, 20, Color(0.8, 0.78, 0.7)))
		if sel:
			v.add_child(_lbl("✔ محددة", 22, Color(0.5, 1, 0.5)))
		var mid: int = m.id
		c.pressed.connect(func(): _pick_map(mid))
		hb.add_child(c)
		cards.append(c)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	var rb := _btn("عشوائية", func(): _pick_map(0), false, 64)
	rb.custom_minimum_size = Vector2(240, 64)
	var bb := _btn("رجوع", func(): _show("main" if g.menu_from_main else "pause"), false, 64)
	bb.custom_minimum_size = Vector2(240, 64)
	row.add_child(rb)
	row.add_child(bb)
	root.add_child(row)
	_fade_in(cards)

func _pick_map(id: int) -> void:
	g.S.map = 0
	if id > 0:
		g.op = g.MAPIDS.find(id) * 3
	g.save_cfg()
	Engine.set_meta("skip_menu", true)
	get_tree().reload_current_scene()

func _row(vb: VBoxContainer, name: String, ctl: Control) -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(0, 54)
	var l := _lbl(name, 28, cream, HORIZONTAL_ALIGNMENT_RIGHT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	ctl.custom_minimum_size = Vector2(330, 48)
	ctl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ctl)
	vb.add_child(h)

func _slider(key: String, mn: float, mx: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = 0.05
	s.value = g.S[key]
	for e in [["slider", Color(0.22, 0.23, 0.25)], ["grabber_area", gold], ["grabber_area_highlight", gold.lightened(0.15)]]:
		var sbx := _sb(e[1], Color(0, 0, 0, 0), 0, 6)
		sbx.content_margin_top = 6
		sbx.content_margin_bottom = 6
		sbx.shadow_size = 0
		s.add_theme_stylebox_override(e[0], sbx)
	s.add_theme_icon_override("grabber", knob)
	s.add_theme_icon_override("grabber_highlight", knob)
	s.value_changed.connect(func(v: float):
		g.S[key] = v
		g.apply_settings())
	return s

func _toggle(key: String) -> Button:
	var b := Button.new()
	var upd := func():
		var on: bool = g.S[key]
		b.text = "مفعّل" if on else "متوقف"
		var bg := Color(0.2, 0.5, 0.25, 0.95) if on else Color(0.3, 0.16, 0.14, 0.95)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, _sb(bg, gold, 2, 12))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(func():
		g.S[key] = not g.S[key]
		g.apply_settings()
		upd.call())
	upd.call()
	return b

func _settings() -> void:
	_dim(0.85)
	var vb := _center_panel(760)
	vb.add_child(_lbl("الإعدادات", 40, gold))
	var items: Array = []
	_row(vb, "مستوى الصوت", _slider("vol", 0.0, 1.0))
	_row(vb, "حساسية التصويب", _slider("sens", 0.4, 2.0))
	_row(vb, "الظلال (أداء أقل)", _toggle("shadows"))
	_row(vb, "اهتزاز الكاميرا", _toggle("shake"))
	_row(vb, "اهتزاز الهاتف", _toggle("vib"))
	var b := _btn("حفظ ورجوع", func():
		g.save_cfg()
		_show("main" if g.menu_from_main else "pause"), true, 60)
	vb.add_child(b)

func _pause() -> void:
	_dim(0.6)
	var vb := _center_panel(520)
	vb.add_child(_lbl("إيقاف مؤقت", 46, gold))
	vb.add_child(_btn("متابعة", func(): _show("none"), true))
	vb.add_child(_btn("إعادة العملية", func():
		Engine.set_meta("skip_menu", true)
		get_tree().reload_current_scene()))
	vb.add_child(_btn("اختيار الخريطة", func():
		g.menu_from_main = false
		_show("maps")))
	vb.add_child(_btn("الإعدادات", func():
		g.menu_from_main = false
		_show("settings")))
	vb.add_child(_btn("القائمة الرئيسية", func(): get_tree().reload_current_scene()))

func _wl(t: String, size: int, col: Color) -> Label:
	var l := _lbl(t, size, col, HORIZONTAL_ALIGNMENT_RIGHT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(820, 0)
	return l

func _short(t: String, n: int) -> String:
	if t.length() <= n:
		return t
	var cut := t.substr(0, n)
	var p := maxi(cut.rfind("،"), cut.rfind(" "))
	return (cut.substr(0, p) if p > n / 2 else cut) + "…"

func _card(title: String, body: String, col: Color, size: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _sb(Color(0.1, 0.11, 0.13, 0.96), col, 2, 14))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mc := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + k, 14)
	pc.add_child(mc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	mc.add_child(vb)
	var t := _lbl(title, 20, col, HORIZONTAL_ALIGNMENT_RIGHT)
	vb.add_child(t)
	var b := _lbl(body, size, cream, HORIZONTAL_ALIGNMENT_RIGHT)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(440, 0)
	vb.add_child(b)
	return pc

func _brief() -> void:
	_dim(0.75)
	var o: Dictionary = g._cop()
	var vb := _center_panel(1060)
	var hd := _lbl(String(o.map), 26, gold)
	vb.add_child(hd)
	vb.add_child(_lbl(String(o.n), 24, cream))
	var line := ColorRect.new()
	line.color = Color(gold.r, gold.g, gold.b, 0.5)
	line.custom_minimum_size = Vector2(0, 2)
	vb.add_child(line)
	var st := _short(String(o.story), 150)
	if st.length() > 0:
		var sl := _wl(st, 18, Color(0.82, 0.8, 0.72))
		sl.custom_minimum_size = Vector2(980, 0)
		sl.visible_ratio = 0.0
		vb.add_child(sl)
		create_tween().tween_property(sl, "visible_ratio", 1.0, 2.2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var sd: Array = o.side
	var sdt := ""
	for i in mini(sd.size(), 2):
		sdt += "◆ " + _short(String(sd[i]), 70) + "\n"
	row.add_child(_card("المهمة الرئيسية", _short(String(o.main), 110), gold, 20))
	row.add_child(_card("المهام الجانبية", sdt.strip_edges(), Color(0.8, 0.55, 1.0), 17))
	vb.add_child(row)
	vb.add_child(_btn("انطلق", func(): _show("none"), true, 60))


const UNITS := [["car", "مدرّعة دعم", 100, "مركبة مسلحة سريعة ترافقك"], ["heavy", "دبابة ثقيلة", 220, "حماية أمامية وقوة نيران عالية"], ["heli", "مروحية هجومية", 300, "غطاء جوي ضد الآليات"]]
const UPGS := [["dmg", "قوة النيران", 180, "+8% ضرر لكل مستوى"], ["hp", "تدريع الفرقة", 180, "-8% ضرر مستلم لكل مستوى"]]

func _army() -> void:
	_dim(0.7)
	var vb := _center_panel(900)
	vb.add_child(_lbl("الحظيرة وبناء الجيش", 40, gold))
	var cl := _lbl("الرصيد: %d  (يزداد بالتدمير وإنهاء العمليات)" % g.cr, 22, Color(0.6, 1, 0.6))
	vb.add_child(cl)
	for e in UNITS:
		var k: String = e[0]
		var n := int(g.army[k])
		var b := _btn("شراء  (%d)" % e[2], func():
			if g.cr >= e[2] and int(g.army[k]) < 4:
				g.cr -= e[2]
				g.army[k] = int(g.army[k]) + 1
				g.save_cfg()
				g.ui_click()
				_show("army"), false, 48)
		b.disabled = g.cr < e[2] or n >= 4
		_row(vb, "%s  ×%d   —  %s" % [e[1], n, e[3]], b)
	for e in UPGS:
		var k2: String = e[0]
		var lv := int(g.upg[k2])
		var b2 := _btn("ترقية  (%d)" % (e[2] + lv * 120), func():
			var cost: int = e[2] + int(g.upg[k2]) * 120
			if g.cr >= cost and int(g.upg[k2]) < 5:
				g.cr -= cost
				g.upg[k2] = int(g.upg[k2]) + 1
				g.save_cfg()
				g.ui_click()
				_show("army"), false, 48)
		b2.disabled = g.cr < e[2] + lv * 120 or lv >= 5
		_row(vb, "%s  مستوى %d   —  %s" % [e[1], lv, e[3]], b2)
	vb.add_child(_btn("رجوع", func(): _show("main"), true, 60))
