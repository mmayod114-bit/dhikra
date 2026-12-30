class_name Notify
extends Control
## إشعارات بأسلوب Mirage: شرائط داكنة شفافة تتلاشى أطرافها، ذهب رفيع، وحركة التقاط (انزلاق، لمعة، جمر، نبض).

const NAVY := Color(0.09, 0.12, 0.17)
const GOLD := Color(0.83, 0.70, 0.46)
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
static var tense := 0.0 # 0 هادئ، 1 مكشوف: تحمرّ الحدود
var _snd: AudioStreamPlayer
var cards: Array = [] # [عنوان، نص]
var _card_t := 0.0

func _ready() -> void:
	inst = self
	_f = load("res://font.ttf")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_snd = AudioStreamPlayer.new()
	_snd.stream = _clink()
	_snd.volume_db = -12.0
	add_child(_snd)

# صليل معدني خافت مولَّد بالكود (ليس موسيقى)
func _clink() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(9000)
	var rng := RandomNumberGenerator.new()
	for i in 4500:
		var t := i / 22050.0
		var v := (sin(TAU * 2350.0 * t) * 0.5 + sin(TAU * 3720.0 * t) * 0.3) * exp(-t * 28.0) + rng.randf_range(-0.4, 0.4) * exp(-t * 160.0)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 16000.0))
	wav.data = data
	return wav

func _ping() -> void:
	if _snd.is_inside_tree():
		_snd.play()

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
		inst._ping()
		inst._rep = {"t": 0.0, "name": name_, "pips": clampi(int(ceil(trust / 20.0)), 0, 5)}

static func ammo(note: String, plus: int = 0) -> void:
	if inst != null and (inst._ammo.is_empty() or inst._ammo["t"] > 1.5):
		inst._ammo = {"t": 0.0, "note": note, "plus": plus}

static func weapon(name_: String) -> void:
	if inst != null:
		inst._weapon = {"t": 0.0, "name": name_}
		inst._ping()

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
	if not cards.is_empty() and _card_t == 0.0:
		_card_t = 0.001
		_ping()
	queue_redraw()

# ظهور ثم تلاشٍ
func _alpha(d: Dictionary, life: float) -> float:
	if d.is_empty() or d["t"] > life:
		return 0.0
	return clampf(minf(d["t"] * 5.0, (life - d["t"]) * 3.0), 0.0, 1.0)

# انزلاق من اليمين بتخميد
func _slide(t: float) -> float:
	return (1.0 - ease(clampf(t * 3.0, 0.0, 1.0), 0.25)) * 90.0

func _edge() -> Color:
	return GOLD.lerp(Color(0.95, 0.32, 0.18), tense * (0.75 + 0.25 * sin(Time.get_ticks_msec() / 130.0)))

func _diamond(c: Vector2, r: float, col: Color, fill := true) -> void:
	var p := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if fill:
		draw_colored_polygon(p, col)
	else:
		p.append(p[0])
		draw_polyline(p, col, 1.3, true)

# شريط داكن يتلاشى يسارًا، خيط رفيع أعلى وأسفل، ولمعة تعبر مرة عند الظهور
func _strip(r: Rect2, a: float, t: float) -> void:
	var x0 := r.position.x
	var x1 := x0 + r.size.x * 0.35
	var y0 := r.position.y
	var y1 := r.end.y
	var solid := Color(NAVY, 0.82 * a)
	var none := Color(NAVY, 0.0)
	draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]), PackedColorArray([none, solid, solid, none]))
	draw_rect(Rect2(x1, y0, r.end.x - x1, r.size.y), solid)
	for y: float in [y0, y1]:
		draw_polyline_colors(PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(r.end.x, y)]),
			PackedColorArray([Color(_edge(), 0.0), Color(_edge(), 0.45 * a), Color(_edge(), 0.45 * a)]), 1.0)
	var k := (t - 0.15) / 0.7
	if k > 0.0 and k < 1.0:
		var sx := x0 + r.size.x * k
		var clear := Color(1, 0.93, 0.7, 0.0)
		var lit := Color(1, 0.93, 0.7, 0.22 * a * sin(k * PI))
		draw_polygon(PackedVector2Array([Vector2(sx - 40, y0), Vector2(sx, y0), Vector2(sx - 14, y1), Vector2(sx - 54, y1)]), PackedColorArray([clear, lit, lit, clear]))

# وهج ناعم
func _glow(c: Vector2, r: float, col: Color) -> void:
	for i in 6:
		draw_circle(c, r * (1.0 - i * 0.14), Color(col, col.a * 0.07))

# جمرات تتطاير من نقطة
func _embers(at: Vector2, t: float, n: int, a: float) -> void:
	for i in n:
		var f := fmod(t * 1.4 + i * 0.618, 1.0)
		var dir := Vector2(-fmod(i * 0.37, 1.0) * 38.0, (fmod(i * 0.71, 1.0) - 0.7) * 28.0)
		draw_circle(at + dir * f + Vector2(0, -10.0 * f * f), 2.2 * (1.0 - f), Color(1.0, 0.6 + 0.3 * fmod(i * 0.29, 1.0), 0.2, a * (1.0 - f)))

func _blade(c: Vector2, s: float, a: float) -> void: # خنجر معقوف
	var p := PackedVector2Array()
	for i in 13:
		var k := i / 12.0
		p.append(c + (Vector2(-9, 9).lerp(Vector2(14, -14), k) + Vector2(1, 1) * sin(k * PI) * 7.0) * s)
	for i in 13:
		var k := 1.0 - i / 12.0
		p.append(c + (Vector2(-9, 9).lerp(Vector2(14, -14), k) + Vector2(1, 1) * sin(k * PI) * 1.0 - Vector2(2, 2) * (1.0 - k)) * s)
	draw_colored_polygon(p, Color(CREAM, a))
	draw_line(c + Vector2(-13, 4) * s, c + Vector2(-4, 13) * s, Color(GOLD, a), 2.5 * s, true)
	draw_line(c + Vector2(-9, 9) * s, c + Vector2(-16, 16) * s, Color(GOLD, a), 3.0 * s, true)

func _scroll(c: Vector2, a: float) -> void:
	draw_rect(Rect2(c - Vector2(8, 11), Vector2(16, 22)), Color(0.86, 0.76, 0.54, a))
	draw_rect(Rect2(c - Vector2(8, 11), Vector2(4, 22)), Color(0.6, 0.48, 0.3, a))
	for i in 3:
		draw_line(c + Vector2(-1, -5 + i * 5), c + Vector2(5, -5 + i * 5), Color(0.35, 0.27, 0.16, a), 1.0)

func _t(p: Vector2, s: String, w: float, size_: int, col: Color, align := HORIZONTAL_ALIGNMENT_RIGHT) -> void:
	Hud.text(self, _f, p, s, w, size_, col, align)

func _draw() -> void:
	var w := size.x
	var a := _alpha(_xp, 3.2)
	if a > 0.0: # خبرة: شريط رفيع يمتلئ بجمر، وشارة المستوى تنبض
		var t: float = _xp["t"]
		var o := Vector2(w * 0.5 - 200, 56)
		_strip(Rect2(o, Vector2(400, 48)), a, t)
		_t(o + Vector2(70, 21), "+%s خبرة" % digits(_xp["gain"]), 250, 15, Color(CREAM, a))
		_t(o + Vector2(20, 21), "+%d XP" % _xp["gain"], 100, 15, Color(CREAM, a), HORIZONTAL_ALIGNMENT_LEFT)
		var bar := Rect2(o + Vector2(20, 31), Vector2(300, 5))
		draw_rect(bar, Color(0, 0, 0, 0.6 * a))
		var fill: float = bar.size.x * float(_xp["ratio"]) * ease(clampf((t - 0.2) * 1.3, 0.0, 1.0), 0.35)
		draw_rect(Rect2(bar.position, Vector2(fill, 5)), Color(GOLD, a))
		var tip := bar.position + Vector2(fill, 2.5)
		_glow(tip, 16.0, Color(1.0, 0.75, 0.3, a))
		if t < 2.0:
			_embers(tip, t, 14, a)
		var c := o + Vector2(362, 24)
		_glow(c, 34.0 + sin(t * 5.0) * 4.0, Color(1.0, 0.72, 0.28, a))
		_diamond(c, 23.0, Color(NAVY, a))
		_diamond(c, 23.0, Color(_edge(), a), false)
		_diamond(c, 18.0, Color(_edge(), 0.45 * a), false)
		_t(c + Vector2(-20, 7), digits(_xp["level"]), 40, 18, Color(CREAM, a), HORIZONTAL_ALIGNMENT_CENTER)
	var y := 130.0
	a = _alpha(_rep, 3.8)
	if a > 0.0: # سمعة المنطقة: المعيّنات تمتلئ واحدًا بعد الآخر
		var t: float = _rep["t"]
		var o := Vector2(w - 330 + _slide(t), y)
		_strip(Rect2(o, Vector2(330, 74)), a, t)
		_t(o + Vector2(20, 28), "سمعة المنطقة · %s" % _rep["name"], 290, 17, Color(CREAM, a))
		for i in 4 + int(int(_rep["pips"]) > 4):
			var p := o + Vector2(298 - i * 30, 52)
			var k := clampf((t - 0.35 - i * 0.18) * 5.0, 0.0, 1.0)
			_diamond(p, 11.0, Color(CREAM, 0.55 * a), false)
			if i < int(_rep["pips"]) and k > 0.0:
				_glow(p, 20.0 * (2.0 - k), Color(0.9, 0.95, 1.0, a))
				_diamond(p, 7.0 * (1.0 + (1.0 - k) * 0.9), Color(CREAM, a * k))
		y += 84.0
	if not cards.is_empty(): # التقاط: شريط بأيقونة وخيط ذهبي على اليمين
		var t := _card_t
		var ca := clampf(minf(t * 5.0, (3.2 - t) * 3.0), 0.0, 1.0)
		var o := Vector2(w - 340 + _slide(t), y)
		_strip(Rect2(o, Vector2(340, 46)), ca, t)
		draw_rect(Rect2(o + Vector2(322, 6), Vector2(3, 34)), Color(_edge(), ca))
		_glow(o + Vector2(323, 23), 20.0, Color(1.0, 0.8, 0.4, ca))
		var pop := 1.0 + maxf(0.0, 0.4 - t) * 1.6
		draw_set_transform(o + Vector2(300, 23), 0.0, Vector2(pop, pop))
		_scroll(Vector2.ZERO, ca)
		draw_set_transform(Vector2.ZERO)
		if t < 1.2:
			_embers(o + Vector2(300, 23), t, 10, ca)
		var long: String = "%s — %s" % [cards[0][0], cards[0][1]]
		_t(o + Vector2(10, 29), long if _f.get_string_size(long, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < 270.0 else str(cards[0][0]), 272, 15, Color(CREAM, ca))
	a = _alpha(_weapon, 4.0)
	if a > 0.0: # سلاح جديد // NEW WEAPON
		var t: float = _weapon["t"]
		var o := Vector2(w - 380 + _slide(t), size.y - 200)
		_strip(Rect2(o, Vector2(352, 44)), a, t)
		_t(o + Vector2(10, 28), "سلاح جديد // NEW WEAPON", 292, 16, Color(CREAM, a))
		_t(o + Vector2(10, 62), str(_weapon["name"]), 330, 14, Color(GOLD, a * clampf((t - 0.5) * 3.0, 0.0, 1.0)))
		var c := o + Vector2(340, 22)
		var pop := ease(clampf((t - 0.15) * 3.0, 0.0, 1.0), 0.3)
		_glow(c, 44.0 + sin(t * 6.0) * 5.0, Color(1.0, 0.78, 0.35, a))
		draw_circle(c, 30.0 * pop, Color(NAVY, a))
		draw_arc(c, 30.0 * pop, -PI / 2, -PI / 2 + TAU * clampf((t - 0.2) * 1.6, 0.0, 1.0), 48, Color(_edge(), a), 2.0, true)
		draw_set_transform(c, (1.0 - pop) * -1.6, Vector2(pop, pop))
		_blade(Vector2.ZERO, 1.15, a)
		draw_set_transform(Vector2.ZERO)
		if t > 0.3 and t < 1.6:
			_embers(c, t, 16, a)
	a = _alpha(_ammo, 2.6)
	if a > 0.0: # العتاد: معيّن يتوهج ببخار كهرماني وشريط متدرج
		var t: float = _ammo["t"]
		var o := Vector2(24 - _slide(t), size.y * 0.5)
		var c := o + Vector2(28, 28)
		var hot := 0.6 + 0.4 * sin(t * 7.0)
		_glow(c, 46.0, Color(AMBER, a * hot))
		for i in 7: # بخار خفيف
			var f := fmod(t * 0.8 + i * 0.143, 1.0)
			draw_circle(c + Vector2(sin(i * 2.1 + t * 2.0) * 16.0, -14.0 - f * 34.0), 3.0 + f * 7.0, Color(1.0, 0.72, 0.4, 0.14 * a * (1.0 - f)))
		var x := o.x + 52.0
		var width := 210.0 * ease(clampf(t * 2.5, 0.0, 1.0), 0.3)
		draw_polygon(PackedVector2Array([Vector2(x, o.y + 16), Vector2(x + width, o.y + 16), Vector2(x + width, o.y + 40), Vector2(x, o.y + 40)]),
			PackedColorArray([Color(AMBER, 0.95 * a), Color(AMBER, 0.0), Color(AMBER, 0.0), Color(AMBER, 0.95 * a)]))
		_t(Vector2(x + 8, o.y + 33), str(_ammo["note"]), 230, 14, Color(CREAM, a), HORIZONTAL_ALIGNMENT_LEFT)
		_diamond(c, 30.0, Color(NAVY, a))
		_diamond(c, 30.0, Color(_edge(), a), false)
		draw_arc(c + Vector2(-3, 0), 13.0, -PI * 0.42, PI * 0.42, 16, Color(CREAM, a), 2.0, true)
		_blade(c, 0.8, a)
	a = _alpha(_hide, 3.0)
	if a > 0.0:
		_wheel(Vector2(w - 110, size.y - 355), a)

# عجلة المخابئ: تلتف عند الظهور، والخيار القريب متوهج والباقي برونزي خافت
func _wheel(c: Vector2, a: float) -> void:
	var t: float = _hide["t"]
	var spin := (1.0 - ease(clampf(t * 2.5, 0.0, 1.0), 0.25)) * -1.8
	var items := [["boat", "القارب"], ["hay", "القش"], ["cart", "العربة"], ["house", "المسكن"]]
	draw_circle(c, 78.0, Color(NAVY, 0.7 * a))
	draw_arc(c, 78.0, 0, TAU, 64, Color(_edge(), 0.6 * a), 1.2, true)
	draw_arc(c, 24.0, 0, TAU, 32, Color(_edge(), 0.4 * a), 1.0, true)
	for i in 4:
		var ang := spin - PI / 2 + i * PI / 2
		var p := c + Vector2(cos(ang), sin(ang)) * 50.0
		var on: bool = _hide["kind"] == items[i][0]
		var col := Color(1.0, 0.84, 0.42, a) if on else Color(0.55, 0.45, 0.3, 0.7 * a)
		if on:
			draw_arc(c, 71.0, ang - 0.65, ang + 0.65, 24, Color(1.0, 0.8, 0.4, a), 6.0, true)
			_glow(p, 34.0 + sin(t * 6.0) * 3.0, Color(1.0, 0.75, 0.3, a))
		match items[i][0]:
			"hay":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-13, 9), p + Vector2(-7, -4), p + Vector2(0, -10), p + Vector2(7, -4), p + Vector2(13, 9)]), col)
			"boat":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-14, 3), p + Vector2(14, 3), p + Vector2(7, 10), p + Vector2(-8, 10)]), col)
				draw_colored_polygon(PackedVector2Array([p + Vector2(1, -12), p + Vector2(11, 0), p + Vector2(1, 0)]), col)
			"house":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -1), p + Vector2(0, -11), p + Vector2(13, -1)]), col)
				draw_rect(Rect2(p + Vector2(-9, -1), Vector2(18, 10)), col)
			_:
				draw_rect(Rect2(p + Vector2(-12, -7), Vector2(24, 9)), col)
				for x: float in [-7.0, 7.0]:
					draw_arc(p + Vector2(x, 6), 4.5, 0, TAU, 12, col, 2.0, true)
		if on:
			_t(c + Vector2(-60, 100), items[i][1], 120, 14, Color(CREAM, a), HORIZONTAL_ALIGNMENT_CENTER)
