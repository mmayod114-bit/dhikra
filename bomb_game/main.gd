extends Control
# فرقة التفكيك: فكّك القنبلة بقراءة الدليل قبل انتهاء الوقت

const COLS := {"red": Color(0.86, 0.2, 0.18), "blue": Color(0.2, 0.45, 0.9), "yellow": Color(0.95, 0.8, 0.2), "white": Color(0.92, 0.92, 0.9), "black": Color(0.1, 0.1, 0.12)}
const CNAME := {"red": "أحمر", "blue": "أزرق", "yellow": "أصفر", "white": "أبيض", "black": "أسود"}
const SYM := [["ص", "ج", "ق", "ن", "ع", "ه", "ف"], ["ك", "ص", "ه", "ت", "ز", "ن", "ط"], ["ع", "ل", "ظ", "ق", "ش", "ك", "ر"]]
const LAMPS := {"amber": Color(1.0, 0.7, 0.15), "blue": Color(0.3, 0.6, 1.0), "green": Color(0.3, 0.9, 0.4)}
const LNAME := {"amber": "كهرمانية", "blue": "زرقاء", "green": "خضراء"}
const BRASS := Color(0.78, 0.6, 0.28)
const MAX_STRIKES := 3

var font: FontFile
var theme_t: Theme
var level := 1
var best := 1
var serial := ""
var sdig: Array = []
var time_left := 0.0
var strikes := 0
var running := false
var mods: Array = []
var cur := 0
var solved: Array = []
var wires: Array = []
var kp_syms: Array = []
var kp_order: Array = []
var kp_pos := 0
var dial_val := [0, 0, 0]
var dial_target := [0, 0, 0]
var sw_lamp: Array = []
var sw_state := [false, false, false, false, false]
var timer_l: Label
var lvl_l: Label
var ser_l: Label
var strike_lamps: Array = []
var area: PanelContainer
var nav: HBoxContainer
var nav_btns: Array = []
var overlay: Control
var manual_layer: Control
var flash: ColorRect
var shake := 0.0
var last_sec := -1
var sfx := {}
var players: Array = []
var rng := RandomNumberGenerator.new()
var test_mode := false

func _ready() -> void:
	rng.randomize()
	font = load("res://font.ttf")
	theme_t = Theme.new()
	theme_t.default_font = font
	theme_t.default_font_size = 30
	theme = theme_t
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	_load()
	_make_sounds()
	_build_ui()
	test_mode = "--test" in OS.get_cmdline_user_args()
	start_level(level)
	if test_mode:
		_self_test()

func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://save.cfg") == OK:
		best = int(cf.get_value("g", "best", 1))
		level = best

func _save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("g", "best", best)
	cf.save("user://save.cfg")

# ---------- الأصوات: آلية فقط ----------
func _wav(data: PackedFloat32Array, rate := 22050) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(data.size() * 2)
	for i in data.size():
		var v := int(clampf(data[i], -1.0, 1.0) * 32000.0)
		b[i * 2] = v & 0xFF
		b[i * 2 + 1] = (v >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = b
	return w

func _tone(freq: float, dur: float, decay: float, square := false, noise := 0.0) -> AudioStreamWAV:
	var n := int(22050.0 * dur)
	var d := PackedFloat32Array()
	d.resize(n)
	for i in n:
		var t := float(i) / 22050.0
		var s := sin(TAU * freq * t)
		if square:
			s = 1.0 if s > 0.0 else -1.0
		s = s * (1.0 - noise) + (rng.randf() * 2.0 - 1.0) * noise
		d[i] = s * exp(-t * decay) * 0.6
	return _wav(d)

func _make_sounds() -> void:
	sfx["tick"] = _tone(1500.0, 0.03, 120.0)
	sfx["tick2"] = _tone(2100.0, 0.03, 120.0)
	sfx["click"] = _tone(700.0, 0.04, 90.0, false, 0.3)
	sfx["cut"] = _tone(300.0, 0.12, 30.0, false, 0.9)
	sfx["strike"] = _tone(140.0, 0.35, 5.0, true)
	sfx["ok"] = _tone(220.0, 0.25, 12.0)
	sfx["win"] = _tone(330.0, 0.5, 6.0)
	sfx["boom"] = _tone(60.0, 1.6, 2.2, false, 0.75)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

func play(k: String) -> void:
	for p in players:
		if not p.playing:
			p.stream = sfx[k]
			p.play()
			return

# ---------- الواجهة ----------
func _sb(c: Color, r := 14, bc := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.border_color = bc
	s.set_border_width_all(bw)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _btn(t: String, sz := 30) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", sz)
	b.add_theme_stylebox_override("normal", _sb(Color(0.2, 0.22, 0.26), 12, BRASS, 3))
	b.add_theme_stylebox_override("hover", _sb(Color(0.26, 0.28, 0.33), 12, BRASS, 3))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.34, 0.3, 0.2), 12, BRASS, 3))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.15, 0.16, 0.18), 12, Color(0.3, 0.3, 0.3), 2))
	b.custom_minimum_size = Vector2(110, 64)
	b.pressed.connect(func(): play("click"))
	return b

func _lbl(t: String, sz := 30, col := Color(0.95, 0.9, 0.8)) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.08, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 14
	root.offset_right = -14
	root.offset_top = 10
	root.offset_bottom = -10
	root.add_theme_constant_override("separation", 10)
	add_child(root)
	# الشريط العلوي
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	root.add_child(top)
	var tp := PanelContainer.new()
	tp.add_theme_stylebox_override("panel", _sb(Color(0.02, 0.05, 0.03), 10, Color(0.3, 0.3, 0.3), 3))
	top.add_child(tp)
	timer_l = _lbl("00:00", 58, Color(0.35, 1.0, 0.45))
	timer_l.custom_minimum_size = Vector2(190, 0)
	timer_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tp.add_child(timer_l)
	var sp := HBoxContainer.new()
	sp.add_theme_constant_override("separation", 8)
	sp.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(sp)
	for i in MAX_STRIKES:
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(34, 34)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.color = Color(0.25, 0.1, 0.1)
		sp.add_child(c)
		strike_lamps.append(c)
	ser_l = _lbl("", 30, Color(0.9, 0.85, 0.6))
	ser_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ser_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ser_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(ser_l)
	lvl_l = _lbl("", 30)
	lvl_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(lvl_l)
	var mb := _btn("الدليل")
	mb.pressed.connect(open_manual)
	top.add_child(mb)
	# منطقة الوحدة
	area = PanelContainer.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.add_theme_stylebox_override("panel", _sb(Color(0.16, 0.17, 0.2), 18, BRASS, 4))
	root.add_child(area)
	nav = HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 12)
	root.add_child(nav)
	flash = ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.z_index = 50
	add_child(flash)

func _clear(n: Node) -> void:
	for c in n.get_children():
		c.queue_free()

# ---------- توليد القنبلة ----------
func start_level(l: int) -> void:
	level = l
	strikes = 0
	running = false
	cur = 0
	kp_pos = 0
	sw_state = [false, false, false, false, false]
	dial_val = [0, 0, 0]
	var letters := "ABDEFGHKLMNPRSTXZ"
	serial = "%s%s-%d%d%d%d" % [letters[rng.randi() % letters.length()], letters[rng.randi() % letters.length()], rng.randi() % 10, rng.randi() % 10, rng.randi() % 10, rng.randi() % 10]
	sdig = []
	for ch in serial:
		if ch.is_valid_int():
			sdig.append(int(ch))
	var all := ["wires", "keypad", "dials", "valves"]
	var cnt := mini(2 + (l - 1) / 1, 4)
	mods = all.slice(0, cnt)
	solved = []
	for i in mods.size():
		solved.append(false)
	time_left = maxf(90.0, 70.0 * mods.size() + 40.0 - 6.0 * float(l))
	_gen_wires()
	_gen_keypad()
	dial_target = [(sdig[0] + sdig[1] + sdig[2] + sdig[3]) % 10, sdig[3], (sdig[0] + sdig[3]) % 10]
	sw_lamp = []
	for i in 5:
		sw_lamp.append(["amber", "blue", "green"][rng.randi() % 3])
	ser_l.text = "الرقم التسلسلي: " + serial
	lvl_l.text = "المرحلة %d" % level
	_refresh_nav()
	_show_mod(0)
	_refresh_strikes()
	_close_overlay()
	running = true
	last_sec = -1

func _gen_wires() -> void:
	wires = []
	var n := 4 + rng.randi() % 3
	var keys := ["red", "blue", "yellow", "white", "black"]
	for i in n:
		wires.append(keys[rng.randi() % 5])

func wire_answer() -> int:
	var reds := 0
	var blues := 0
	var last_red := -1
	var blue_i := -1
	for i in wires.size():
		if wires[i] == "red":
			reds += 1
			last_red = i
		if wires[i] == "blue":
			blues += 1
			blue_i = i
	if reds == 0:
		return 1
	if wires[wires.size() - 1] == "white":
		return 0
	if blues == 1:
		return blue_i
	if reds > 1 and int(sdig[3]) % 2 == 1:
		return last_red
	return wires.size() - 1

func _gen_keypad() -> void:
	var col: Array = SYM[rng.randi() % 3]
	var idx := [0, 1, 2, 3, 4, 5, 6]
	idx.shuffle()
	var pick: Array = idx.slice(0, 4)
	pick.sort()
	kp_order = []
	for i in pick:
		kp_order.append(col[i])
	kp_syms = kp_order.duplicate()
	kp_syms.shuffle()

func switch_answer(i: int) -> bool:
	var l: String = sw_lamp[i]
	if l == "amber":
		return true
	if l == "blue":
		return false
	return int(sdig[3]) % 2 == 0

# ---------- الوحدات ----------
func _refresh_nav() -> void:
	_clear(nav)
	nav_btns = []
	var names := {"wires": "الأسلاك", "keypad": "الحروف", "dials": "الأقراص", "valves": "الصمامات"}
	for i in mods.size():
		var b := _btn(names[mods[i]] + (" ✓" if solved[i] else ""), 28)
		b.custom_minimum_size = Vector2(190, 64)
		var idx := i
		b.pressed.connect(func(): _show_mod(idx))
		nav.add_child(b)
		nav_btns.append(b)

func _refresh_strikes() -> void:
	for i in MAX_STRIKES:
		strike_lamps[i].color = Color(1.0, 0.15, 0.1) if i < strikes else Color(0.25, 0.1, 0.1)

func _show_mod(i: int) -> void:
	cur = i
	_clear(area)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	area.add_child(vb)
	if solved[i]:
		var l := _lbl("تم حل هذه الوحدة ✓", 44, Color(0.4, 1.0, 0.5))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
		return
	match mods[i]:
		"wires":
			_ui_wires(vb)
		"keypad":
			_ui_keypad(vb)
		"dials":
			_ui_dials(vb)
		"valves":
			_ui_valves(vb)

func _ui_wires(vb: VBoxContainer) -> void:
	var t := _lbl("اقطع السلك الصحيح", 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	for i in wires.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 38)
		b.add_theme_stylebox_override("normal", _sb(COLS[wires[i]], 8, Color(0, 0, 0), 2))
		b.add_theme_stylebox_override("hover", _sb(COLS[wires[i]].lightened(0.15), 8, Color(0, 0, 0), 2))
		b.add_theme_stylebox_override("pressed", _sb(COLS[wires[i]].darkened(0.3), 8, Color(0, 0, 0), 2))
		var idx := i
		b.pressed.connect(func(): _cut(idx, b))
		vb.add_child(b)

func _cut(i: int, b: Button) -> void:
	if not running:
		return
	play("cut")
	if i == wire_answer():
		b.disabled = true
		b.modulate = Color(1, 1, 1, 0.3)
		_solve(cur)
	else:
		b.disabled = true
		b.modulate = Color(1, 1, 1, 0.3)
		_strike()

func _ui_keypad(vb: VBoxContainer) -> void:
	var t := _lbl("اضغط الحروف بالترتيب الصحيح", 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("separation", 20)
	vb.add_child(g)
	for s in kp_syms:
		var b := _btn(s, 64)
		b.custom_minimum_size = Vector2(140, 130)
		var sym: String = s
		b.pressed.connect(func(): _kp(sym, b))
		g.add_child(b)

func _kp(s: String, b: Button) -> void:
	if not running:
		return
	if s == kp_order[kp_pos]:
		kp_pos += 1
		b.disabled = true
		b.modulate = Color(0.5, 1.0, 0.55)
		play("ok")
		if kp_pos >= kp_order.size():
			_solve(cur)
	else:
		kp_pos = 0
		_strike()
		_show_mod(cur)

func _ui_dials(vb: VBoxContainer) -> void:
	var t := _lbl("اضبط الأقراص الثلاثة ثم ثبّت", 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("separation", 40)
	vb.add_child(g)
	for d in 3:
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 6)
		g.add_child(c)
		var up := _btn("▲", 34)
		var lab := _lbl(str(dial_val[d]), 80, Color(1.0, 0.85, 0.4))
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var dn := _btn("▼", 34)
		var di := d
		up.pressed.connect(func():
			dial_val[di] = (dial_val[di] + 1) % 10
			lab.text = str(dial_val[di]))
		dn.pressed.connect(func():
			dial_val[di] = (dial_val[di] + 9) % 10
			lab.text = str(dial_val[di]))
		c.add_child(up)
		c.add_child(lab)
		c.add_child(dn)
	var ok := _btn("تثبيت", 34)
	ok.pressed.connect(_dial_check)
	vb.add_child(ok)

func _dial_check() -> void:
	if not running:
		return
	if dial_val == dial_target:
		_solve(cur)
	else:
		_strike()

func _ui_valves(vb: VBoxContainer) -> void:
	var t := _lbl("اضبط الصمامات ثم ثبّت", 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("separation", 26)
	vb.add_child(g)
	for i in 5:
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 8)
		g.add_child(c)
		var lamp := ColorRect.new()
		lamp.custom_minimum_size = Vector2(70, 40)
		lamp.color = LAMPS[sw_lamp[i]]
		c.add_child(lamp)
		var b := _btn("مغلق" if not sw_state[i] else "مفتوح", 28)
		b.custom_minimum_size = Vector2(130, 80)
		var ii := i
		b.pressed.connect(func():
			sw_state[ii] = not sw_state[ii]
			b.text = "مفتوح" if sw_state[ii] else "مغلق")
		c.add_child(b)
	var ok := _btn("تثبيت", 34)
	ok.pressed.connect(_valve_check)
	vb.add_child(ok)

func _valve_check() -> void:
	if not running:
		return
	for i in 5:
		if sw_state[i] != switch_answer(i):
			_strike()
			return
	_solve(cur)

# ---------- سير اللعب ----------
func _solve(i: int) -> void:
	solved[i] = true
	play("ok")
	_refresh_nav()
	if false in solved:
		var nxt := solved.find(false)
		_show_mod(nxt)
	else:
		_win()

func _strike() -> void:
	strikes += 1
	play("strike")
	shake = 0.5
	_refresh_strikes()
	if strikes >= MAX_STRIKES:
		_explode("ثلاثة أخطاء")

func _explode(why: String) -> void:
	if not running:
		return
	running = false
	play("boom")
	shake = 2.0
	flash.color = Color(1, 0.9, 0.7, 1.0)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 1.2)
	_dust()
	_result("انفجرت القنبلة", why + "\nحاول مرة أخرى", "إعادة المحاولة", level)

func _win() -> void:
	running = false
	play("win")
	best = maxi(best, level + 1)
	_save()
	_result("تم التفكيك ✓", "أحسنت. المرحلة القادمة أصعب.", "المرحلة التالية", level + 1)

func _dust() -> void:
	var p := CPUParticles2D.new()
	p.position = size * 0.5
	p.amount = 90
	p.lifetime = 1.8
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 200.0
	p.initial_velocity_max = 700.0
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 6.0
	p.scale_amount_max = 18.0
	p.color = Color(0.55, 0.5, 0.45, 0.8)
	p.z_index = 40
	add_child(p)
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)

func _result(title: String, sub: String, btn: String, nxt: int) -> void:
	_close_overlay()
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.78)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 60
	add_child(overlay)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(cc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	cc.add_child(vb)
	var t := _lbl(title, 64, Color(1.0, 0.85, 0.4))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var s := _lbl(sub, 34)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(s)
	var b := _btn(btn, 38)
	b.custom_minimum_size = Vector2(320, 84)
	b.pressed.connect(func(): start_level(nxt))
	vb.add_child(b)

func _close_overlay() -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null
	if manual_layer != null and is_instance_valid(manual_layer):
		manual_layer.queue_free()
	manual_layer = null

func _process(dt: float) -> void:
	if shake > 0.0:
		shake = maxf(0.0, shake - dt * 2.0)
		position = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * 14.0
	else:
		position = Vector2.ZERO
	if not running:
		return
	time_left -= dt
	var s := int(ceil(maxf(time_left, 0.0)))
	timer_l.text = "%02d:%02d" % [s / 60, s % 60]
	if s != last_sec:
		last_sec = s
		play("tick2" if s <= 30 else "tick")
	timer_l.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25) if s <= 30 else Color(0.35, 1.0, 0.45))
	if time_left <= 0.0:
		_explode("انتهى الوقت")

# ---------- الدليل ----------
func open_manual() -> void:
	if manual_layer != null and is_instance_valid(manual_layer):
		manual_layer.queue_free()
		manual_layer = null
		return
	manual_layer = ColorRect.new()
	(manual_layer as ColorRect).color = Color(0.1, 0.08, 0.05, 0.97)
	manual_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	manual_layer.z_index = 55
	add_child(manual_layer)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 20
	vb.offset_right = -20
	vb.offset_top = 10
	vb.offset_bottom = -10
	manual_layer.add_child(vb)
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 10)
	vb.add_child(tb)
	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 30)
	body.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body)
	var pages := manual_pages()
	for k in pages.keys():
		var b := _btn(k, 26)
		b.custom_minimum_size = Vector2(120, 54)
		var key: String = k
		b.pressed.connect(func(): body.text = pages[key])
		tb.add_child(b)
	var close := _btn("إغلاق", 26)
	close.custom_minimum_size = Vector2(120, 54)
	close.pressed.connect(open_manual)
	tb.add_child(close)
	body.text = pages["عام"]
	vb.add_child(sc)

func manual_pages() -> Dictionary:
	var g := "دليل تفكيك القنابل\n\nكل قنبلة لها رقم تسلسلي في أعلى الشاشة. بعض القواعد تعتمد على آخر رقم فيه وعلى مجموع أرقامه.\nاقرأ قواعد كل وحدة هنا ثم نفّذها. كل خطأ يضيء مصباحًا أحمر، وثلاثة أخطاء تعني الانفجار.\nافتح الوحدات من الأزرار أسفل الشاشة. حُلّت كل الوحدات = تم التفكيك."
	var w := "الأسلاك\n\nطبّق القواعد من الأعلى، وأوّل قاعدة تنطبق تحسم الأمر:\n١. لا يوجد سلك أحمر: اقطع السلك الثاني.\n٢. آخر سلك أبيض: اقطع السلك الأول.\n٣. يوجد سلك أزرق واحد فقط: اقطع السلك الأزرق.\n٤. أكثر من سلك أحمر وآخر رقم في التسلسلي فردي: اقطع آخر سلك أحمر.\n٥. غير ذلك: اقطع آخر سلك."
	var k := "الحروف\n\nلكل عمود ترتيب ثابت من الأعلى للأسفل. ابحث عن العمود الذي يحوي الحروف الأربعة الظاهرة، ثم اضغطها بترتيب ظهورها في ذلك العمود.\n\nالعمود ١: %s\nالعمود ٢: %s\nالعمود ٣: %s" % [" ".join(SYM[0]), " ".join(SYM[1]), " ".join(SYM[2])]
	var d := "الأقراص\n\nاضبط الأرقام الثلاثة (من اليمين إلى اليسار كما تظهر) ثم اضغط تثبيت:\nالقرص الأول: مجموع الأرقام الأربعة في الرقم التسلسلي، خانة آحاده فقط.\nالقرص الثاني: آخر رقم في التسلسلي.\nالقرص الثالث: مجموع أول رقم وآخر رقم، خانة آحاده فقط."
	var v := "الصمامات\n\nلكل صمام مصباح بلون. اضبطه كالتالي ثم اضغط تثبيت:\nمصباح كهرماني: افتح الصمام.\nمصباح أزرق: أغلق الصمام.\nمصباح أخضر: افتحه إن كان آخر رقم في التسلسلي زوجيًا، وإلا أغلقه."
	return {"عام": g, "الأسلاك": w, "الحروف": k, "الأقراص": d, "الصمامات": v}

# ---------- اختبار ذاتي ----------
func _self_test() -> void:
	await get_tree().create_timer(0.5).timeout
	var ok := true
	for l in range(1, 5):
		start_level(l)
		for i in mods.size():
			match mods[i]:
				"wires":
					_cut(wire_answer(), Button.new())
				"keypad":
					for s in kp_order:
						_kp(s, Button.new())
				"dials":
					dial_val = dial_target.duplicate()
					_dial_check()
				"valves":
					for j in 5:
						sw_state[j] = switch_answer(j)
					_valve_check()
		if strikes != 0 or false in solved:
			ok = false
			print("TEST FAIL level ", l, " strikes ", strikes, " solved ", solved)
	print("SELFTEST ", "OK" if ok else "FAIL")
	start_level(4)
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/bomb_a.png")
	_show_mod(1)
	await get_tree().create_timer(0.4).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/bomb_b.png")
	open_manual()
	await get_tree().create_timer(0.4).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/bomb_c.png")
	get_tree().quit()
