class_name Notify
extends Control
## إشعارات على طراز الصورة المعتمدة: كحلي بخطوط ذهبية. خبرة، سمعة، ذخيرة، سلاح جديد، مخابئ، وبطاقة عامة.

const NAVY := Color(0.11, 0.16, 0.23)
const GOLD := Color(0.76, 0.63, 0.40)
const CREAM := Color(0.95, 0.91, 0.82)
const AMBER := Color(0.80, 0.48, 0.14)
const TEAL := Color(0.20, 0.46, 0.48)

static var inst: Notify

var _f: Font
var _xp := {} # {t, gain, ratio, level}
var _rep := {} # {t, name, pips}
var _ammo := {} # {t, note, plus}
var _weapon := {} # {t, name}
var _hide := {} # {t, kind}
var cards: Array = [] # [عنوان، نص]
var _card_t := 0.0

func _ready() -> void:
	inst = self
	_f = load("res://font.ttf")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

static func digits(n: int) -> String:
	var s := str(n)
	for i in 10:
		s = s.replace(str(i), "٠١٢٣٤٥٦٧٨٩"[i])
	return s

static func xp(gain: int, ratio: float, level: int) -> void:
	if inst != null:
		var old: int = inst._xp.get("gain", 0) if inst._xp.get("t", 9.0) < 2.5 else 0
		inst._xp = {"t": 0.0, "gain": old + gain, "ratio": ratio, "level": level}

static func rep(name_: String, trust: int) -> void:
	if inst != null:
		inst._rep = {"t": 0.0, "name": name_, "pips": clampi(int(ceil(trust / 20.0)), 0, 5)}

static func ammo(note: String, plus: int = 0) -> void:
	if inst != null and (inst._ammo.is_empty() or inst._ammo["t"] > 1.5):
		inst._ammo = {"t": 0.0, "note": note, "plus": plus}

static func weapon(name_: String) -> void:
	if inst != null:
		inst._weapon = {"t": 0.0, "name": name_}

static func hideout(kind: String) -> void:
	if inst == null:
		return
	if inst._hide.get("kind", "") == kind and inst._hide["t"] < 3.0:
		inst._hide["t"] = minf(inst._hide["t"], 0.5)
	else:
		inst._hide = {"t": 0.0, "kind": kind}

func _process(dt: float) -> void:
	for d: Dictionary in [_xp, _rep, _ammo, _weapon, _hide]:
		if not d.is_empty():
			d["t"] += dt
	if not cards.is_empty():
		_card_t += dt
		if _card_t > 3.2:
			cards.pop_front()
			_card_t = 0.0
	queue_redraw()

# ظهور بانزلاق ثم تلاشٍ
func _alpha(d: Dictionary, life: float) -> float:
	if d.is_empty() or d["t"] > life:
		return 0.0
	return clampf(minf(d["t"] * 5.0, (life - d["t"]) * 3.0), 0.0, 1.0)

func _star(c: Vector2, r: float, points: int, inner: float, col: Color, width := 0.0) -> void:
	var p := PackedVector2Array()
	for i in points * 2:
		var a := i * PI / points - PI / 2
		p.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * inner))
	if width <= 0.0:
		draw_colored_polygon(p, col)
	else:
		p.append(p[0])
		draw_polyline(p, col, width, true)

func _diamond(c: Vector2, r: float, col: Color, fill := true) -> void:
	var p := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if fill:
		draw_colored_polygon(p, col)
	else:
		p.append(p[0])
		draw_polyline(p, col, 1.2, true)

# لوحة كحلية بإطارين وزوايا مقصوصة وفاصل بمعيّن أسفلها
func _plate(r: Rect2, a: float) -> void:
	for k in 2:
		var q := r.grow(-k * 4.0)
		var c := 10.0
		var p := PackedVector2Array([q.position + Vector2(c, 0), Vector2(q.end.x - c, q.position.y), Vector2(q.end.x, q.position.y + c),
			Vector2(q.end.x, q.end.y - c), q.end - Vector2(c, 0), Vector2(q.position.x + c, q.end.y), Vector2(q.position.x, q.end.y - c), q.position + Vector2(0, c)])
		if k == 0:
			draw_colored_polygon(p, Color(NAVY, 0.93 * a))
		p.append(p[0])
		draw_polyline(p, Color(GOLD, (0.9 if k == 0 else 0.35) * a), 1.6 if k == 0 else 1.0, true)
	var m := Vector2(r.get_center().x, r.end.y - 7.0)
	draw_line(m - Vector2(r.size.x * 0.28, 0), m - Vector2(8, 0), Color(GOLD, 0.5 * a), 1.0)
	draw_line(m + Vector2(8, 0), m + Vector2(r.size.x * 0.28, 0), Color(GOLD, 0.5 * a), 1.0)
	_diamond(m, 4.0, Color(GOLD, a), false)

func _t(p: Vector2, s: String, w: float, size_: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	Hud.text(self, _f, p, s, w, size_, col, align)

func _draw() -> void:
	var w := size.x
	var a := _alpha(_xp, 3.0)
	if a > 0.0: # شريط الخبرة وختم المستوى
		var o := Vector2(w * 0.5 - 190, 58.0 - (1.0 - a) * 20.0)
		_plate(Rect2(o, Vector2(380, 62)), a)
		_t(o + Vector2(16, 24), "+%d XP" % _xp["gain"], 120, 16, Color(CREAM, a), HORIZONTAL_ALIGNMENT_LEFT)
		_t(o + Vector2(186, 24), "+%s خبرة" % digits(_xp["gain"]), 120, 16, Color(CREAM, a), HORIZONTAL_ALIGNMENT_RIGHT)
		var bar := Rect2(o + Vector2(16, 34), Vector2(290, 9))
		draw_rect(bar, Color(0, 0, 0, 0.45 * a))
		var fill: float = bar.size.x * float(_xp["ratio"]) * clampf(_xp["t"] * 2.0, 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(fill, 9)), Color(0.75, 0.88, 0.88, a))
		draw_rect(bar, Color(GOLD, a), false, 1.2)
		_star(bar.position + Vector2(fill, 4.5), 9.0, 4, 0.25, Color(1, 0.97, 0.85, a))
		var c := o + Vector2(342, 31)
		_star(c, 31.0, 8, 0.82, Color(0.30, 0.22, 0.12, a))
		_star(c, 31.0, 8, 0.82, Color(GOLD, a), 1.8)
		_t(c + Vector2(-25, 8), digits(_xp["level"]), 50, 22, Color(CREAM, a))
	a = _alpha(_rep, 3.5)
	if a > 0.0: # سمعة المنطقة: ختم مزخرف وخمسة معيّنات
		var o := Vector2(w - 300 + (1.0 - a) * 40.0, 130)
		_plate(Rect2(o, Vector2(282, 84)), a)
		var c := o + Vector2(46, 40)
		draw_circle(c, 33.0, Color(0.16, 0.20, 0.27, a))
		for r: float in [33.0, 28.0, 12.0]:
			draw_arc(c, r, 0, TAU, 40, Color(GOLD, a), 1.2, true)
		_star(c, 27.0, 12, 0.7, Color(GOLD, a), 1.0)
		_star(c, 18.0, 8, 0.55, Color(GOLD, a), 1.0)
		_t(o + Vector2(90, 30), "سمعة المنطقة", 176, 17, Color(CREAM, a), HORIZONTAL_ALIGNMENT_RIGHT)
		_t(o + Vector2(90, 48), str(_rep["name"]), 176, 12, Color(GOLD, a), HORIZONTAL_ALIGNMENT_RIGHT)
		for i in 5:
			var p := o + Vector2(258 - i * 18, 62)
			_diamond(p, 7.0, Color(GOLD, a), i < int(_rep["pips"]))
	a = _alpha(_ammo, 2.6)
	if a > 0.0: # العتاد والذخيرة
		var o := Vector2(18 - (1.0 - a) * 40.0, size.y * 0.5)
		var c := o + Vector2(40, 40)
		_diamond(c, 46.0, Color(NAVY, 0.95 * a))
		_diamond(c, 46.0, Color(GOLD, a), false)
		_diamond(c, 39.0, Color(GOLD, 0.5 * a), false)
		draw_arc(c + Vector2(-6, 0), 20.0, -PI * 0.42, PI * 0.42, 20, Color(CREAM, a), 2.5, true) # قوس
		draw_line(c + Vector2(2, -19), c + Vector2(2, 19), Color(CREAM, 0.7 * a), 1.0)
		draw_line(c + Vector2(-18, 0), c + Vector2(19, 0), Color(CREAM, a), 2.0) # سهم
		_star(c + Vector2(19, 0), 6.0, 3, 0.3, Color(CREAM, a))
		draw_line(c + Vector2(-12, 16), c + Vector2(14, -14), Color(0.8, 0.86, 0.92, a), 4.0, true) # نصل
		draw_line(c + Vector2(-14, 8), c + Vector2(-4, 18), Color(GOLD, a), 3.0)
		var badge := o + Vector2(76, 6)
		_diamond(badge, 17.0, Color(AMBER, a))
		_diamond(badge, 17.0, Color(GOLD, a), false)
		_t(badge + Vector2(-20, 5), "+%s" % digits(_ammo["plus"]) if _ammo["plus"] > 0 else "!", 40, 15, Color(CREAM, a))
		draw_rect(Rect2(o + Vector2(82, 27), Vector2(190, 24)), Color(AMBER, 0.85 * a))
		_t(o + Vector2(86, 44), str(_ammo["note"]), 182, 14, Color(CREAM, a))
		if _ammo["plus"] > 0:
			draw_rect(Rect2(o + Vector2(82, 54), Vector2(80, 21)), Color(TEAL, 0.85 * a))
			_t(o + Vector2(86, 70), "+%d" % _ammo["plus"], 72, 14, Color(CREAM, a))
	a = _alpha(_weapon, 4.0)
	if a > 0.0: # بطاقة سلاح جديد
		var s := 0.8 + 0.2 * ease(clampf(_weapon["t"] * 3.0, 0.0, 1.0), 0.3)
		var r := Rect2(Vector2(w - 360, size.y * 0.42), Vector2(128, 150) * s)
		draw_rect(r, Color(0.45, 0.34, 0.17, a))
		draw_rect(r.grow(-5), Color(GOLD, a), false, 1.5)
		var c := r.position + Vector2(r.size.x * 0.5, 40 * s)
		draw_line(c + Vector2(-20, 20) * s, c + Vector2(18, -18) * s, Color(CREAM, a), 6.0 * s, true)
		draw_line(c + Vector2(-18, 6) * s, c + Vector2(-6, 18) * s, Color(NAVY, a), 4.0 * s)
		_t(r.position + Vector2(0, 86 * s), "NEW WEAPON", r.size.x, 14, Color(CREAM, a))
		_t(r.position + Vector2(0, 108 * s), "سلاح جديد", r.size.x, 15, Color(CREAM, a))
		_t(r.position + Vector2(4, 134 * s), str(_weapon["name"]), r.size.x - 8, 12, Color(1, 0.95, 0.7, a))
	a = _alpha(_hide, 3.0)
	if a > 0.0:
		_hideouts(Vector2(w - 190, size.y - 290), a)
	if not cards.is_empty(): # بطاقة عامة
		var slide := ease(clampf(minf(_card_t * 4.0, (3.2 - _card_t) * 4.0), 0.0, 1.0), 0.4)
		var o := Vector2(w - 320.0 * slide, 224)
		_plate(Rect2(o, Vector2(300, 74)), slide)
		_diamond(o + Vector2(280, 24), 6.0, Color(AMBER, slide))
		_t(o + Vector2(12, 29), cards[0][0], 256, 18, Color(GOLD, slide), HORIZONTAL_ALIGNMENT_RIGHT)
		_t(o + Vector2(12, 55), cards[0][1], 276, 13, Color(CREAM, slide), HORIZONTAL_ALIGNMENT_RIGHT)

# أيقونات المخابئ الأربع؛ القريب منها متوهج
func _hideouts(o: Vector2, a: float) -> void:
	_plate(Rect2(o, Vector2(172, 150)), a)
	var items := [["boat", "القارب"], ["hay", "القش"], ["cart", "العربة"], ["house", "المسكن"]]
	for i in 4:
		var c := o + Vector2(124 - (i % 2) * 76, 34 + (i / 2) * 62)
		var on: bool = _hide["kind"] == items[i][0]
		var col := Color(1.0, 0.82, 0.35, a) if on else Color(GOLD, 0.55 * a)
		if on:
			draw_circle(c + Vector2(0, 6), 28.0, Color(1.0, 0.75, 0.3, 0.16 * a))
		match items[i][0]:
			"hay":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-18, 12), c + Vector2(-10, -6), c + Vector2(0, -13), c + Vector2(10, -6), c + Vector2(18, 12)]), col)
			"boat":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-19, 3), c + Vector2(19, 3), c + Vector2(10, 12), c + Vector2(-11, 12)]), col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(1, -15), c + Vector2(15, 0), c + Vector2(1, 0)]), col)
				draw_line(c + Vector2(0, -16), c + Vector2(0, 3), col, 2.0)
			"house":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-18, -1), c + Vector2(0, -14), c + Vector2(18, -1)]), col)
				draw_rect(Rect2(c + Vector2(-12, -1), Vector2(24, 13)), col)
			_:
				draw_rect(Rect2(c + Vector2(-16, -8), Vector2(32, 12)), col)
				for x: float in [-9.0, 9.0]:
					draw_arc(c + Vector2(x, 8), 6.0, 0, TAU, 16, col, 2.0, true)
		_t(c + Vector2(-34, 29), items[i][1], 68, 12, Color(CREAM, a))
